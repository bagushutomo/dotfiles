#!/usr/bin/env bash
# Takes a fresh WSL Ubuntu from nothing to the full dev setup.
#
#   git clone https://github.com/<you>/dotfiles.git ~/dotfiles
#   cd ~/dotfiles && ./bootstrap.sh
#
# First run: sets up wsl.conf + zsh (phase 0) and stops so you can restart WSL.
# Second run (after `wsl --shutdown`): installs everything else.
# Safe to re-run any time; every step skips what's already done.
# After it finishes, use ./rebuild.sh for config changes.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
export PATH="$HOME/.local/bin:$PATH" # treehouse/no-mistakes pick ~/.local/bin only if it's on PATH

step() { printf '\n==> %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
skip() { echo "    $1 already installed, skipping"; }

# --- Sanity ------------------------------------------------------------------
if [ "$(id -u)" -eq 0 ]; then
  echo "Run as your normal user (it calls sudo when needed), not as root."
  exit 1
fi
if ! grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
  echo "This doesn't look like WSL. These dotfiles target WSL Ubuntu."
  exit 1
fi

step "Step 0: symlink this repo to ~/.dotfiles"
# home.nix resolves its mkOutOfStoreSymlink paths through ~/.dotfiles.
if [ "$DIR" != "$HOME/.dotfiles" ]; then ln -sfn "$DIR" "$HOME/.dotfiles"; fi
echo "    ~/.dotfiles -> $DIR"

step "Step 1: check user + host in flake.nix"
# Do this before any sudo call: sudo resets $USER.
REAL_USER="$(whoami)"
FLAKE_USER="$(sed -nE 's/^[[:space:]]*user = "([^"]+)";.*/\1/p' "$DIR/flake.nix" | head -n1)"
FLAKE_HOST="$(sed -nE 's/^[[:space:]]*host = "([^"]+)";.*/\1/p' "$DIR/flake.nix" | head -n1)"
if [ -z "$FLAKE_USER" ] || [ -z "$FLAKE_HOST" ]; then
  echo "    Could not find the 'user = ' / 'host = ' lines in flake.nix. Fix flake.nix first."
  exit 1
fi
if [ "$FLAKE_USER" != "$REAL_USER" ]; then
  echo "    flake.nix is configured for user \"$FLAKE_USER\", but you are \"$REAL_USER\"."
  read -r -p "    Rewrite flake.nix's user line to \"$REAL_USER\"? [y/N] " REPLY
  if [ "$REPLY" = "y" ] || [ "$REPLY" = "Y" ]; then
    sed -i -E "s/^([[:space:]]*user = \")[^\"]+(\";.*)/\1${REAL_USER}\2/" "$DIR/flake.nix"
    FLAKE_USER="$REAL_USER"
    echo "    Updated. Review with: git diff flake.nix"
  else
    echo "    Edit the 'user = ' line in flake.nix yourself, then re-run."
    exit 1
  fi
fi
echo "    user: $FLAKE_USER   host: $FLAKE_HOST"

# --- Phase 0 (needs a restart) ---------------------------------------------
step "Step 2: WSL base (wsl.conf, zsh) - restart gate"
NEED_PHASE0=0
cmp -s "$DIR/system/wsl.conf" /etc/wsl.conf || NEED_PHASE0=1
have zsh || NEED_PHASE0=1
if [ "$NEED_PHASE0" -eq 1 ]; then
  "$DIR/scripts/00-wsl-base.sh"
  exit 0
fi
if [ "$(ps -p 1 -o comm=)" != "systemd" ]; then
  echo "    wsl.conf is in place but systemd isn't running yet."
  echo "    Restart WSL from PowerShell:  wsl --shutdown   then re-run ./bootstrap.sh"
  exit 1
fi
if [ "$(hostname)" != "$FLAKE_HOST" ]; then
  echo "    Note: hostname is \"$(hostname)\", flake.nix says \"$FLAKE_HOST\" (set in system/wsl.conf). Continuing."
fi
echo "    systemd running, zsh installed"

# --- Phase 1 -----------------------------------------------------------------
step "Step 3: apt base tools"
sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  git curl wget jq python3 tmux build-essential procps file unzip ca-certificates
mkdir -p "$HOME/.local/bin"

step "Step 4: Determinate Nix"
NIX_PROFILE_SH=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
if [ -x /nix/var/nix/profiles/default/bin/nix ]; then
  skip nix
else
  curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix \
    | sh -s -- install --no-confirm
fi
# shellcheck disable=SC1090
[ -e "$NIX_PROFILE_SH" ] && . "$NIX_PROFILE_SH"

step "Step 5: Starship (binary in ~/.local/bin, config in repo)"
if have starship; then skip starship; else
  curl -sS https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin"
fi
STARSHIP_TOML="$DIR/home/.config/starship.toml"
if [ ! -s "$STARSHIP_TOML" ]; then
  # Top-level keys must come before the preset's [sections], or TOML assigns
  # them to the last section ([zig]) and starship rejects them.
  {
    printf '# Don'\''t hang on slow folders like /mnt/e\ncommand_timeout = 1000\nscan_timeout = 30\n\n'
    starship preset nerd-font-symbols
  } > "$STARSHIP_TOML"
  echo "    generated home/.config/starship.toml - commit it so the next machine reuses it"
else
  echo "    home/.config/starship.toml already in repo"
fi

step "Step 6: Home Manager switch (zsh, git, symlinks, WezTerm copy)"
# Uses the home-manager CLI pinned in flake.lock. -b backs up files it would replace
# (e.g. the temporary ~/.zshrc from phase 0 -> ~/.zshrc.hm-backup).
nix run "$HOME/.dotfiles#home-manager" -- \
  switch -b hm-backup --flake "$HOME/.dotfiles#${FLAKE_USER}@${FLAKE_HOST}"

step "Step 7: Homebrew + Brewfile"
BREW=/home/linuxbrew/.linuxbrew/bin/brew
if [ -x "$BREW" ]; then skip brew; else
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$BREW" shellenv)"
brew bundle --file="$DIR/Brewfile"

step "Step 8: GitHub CLI (apt repo)"
if have gh; then skip gh; else
  sudo mkdir -p -m 755 /etc/apt/keyrings
  out="$(mktemp)"
  wget -nv -O"$out" https://cli.github.com/packages/githubcli-archive-keyring.gpg
  sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg <"$out" >/dev/null
  rm -f "$out"
  sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update && sudo apt-get install -y gh
fi

step "Step 9: Node.js via nvm"
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then skip nvm; else
  # PROFILE=/dev/null: don't let nvm edit ~/.zshrc (Home Manager owns it and loads nvm)
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | PROFILE=/dev/null bash
fi
set +u; . "$NVM_DIR/nvm.sh"; set -u
nvm install --lts
nvm alias default 'lts/*' >/dev/null

step "Step 10: Claude Code"
if have claude; then skip claude; else
  curl -fsSL https://claude.ai/install.sh | bash
fi

step "Step 11: uv (Python tool runner, used by Blender MCP)"
if have uv; then skip uv; else
  curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
fi

step "Step 12: npm globals (Pi, axi tools, backpass)"
npm install -g --ignore-scripts @earendil-works/pi-coding-agent
npm install -g gh-axi chrome-devtools-axi quota-axi lavish-axi backpass

step "Step 13: Herdr + integrations"
if have herdr; then skip herdr; else
  curl -fsSL https://herdr.dev/install.sh | sh
fi
mkdir -p "$HOME/.pi/agent/extensions"
herdr integration install pi
herdr integration install claude

step "Step 14: Firstmate tools (treehouse, no-mistakes)"
if have treehouse; then skip treehouse; else
  curl -fsSL https://kunchenguid.github.io/treehouse/install.sh | sh
fi
if have no-mistakes; then skip no-mistakes; else
  curl -fsSL https://raw.githubusercontent.com/kunchenguid/no-mistakes/main/docs/install.sh | sh
fi

step "Step 15: axi hooks"
gh-axi setup hooks
chrome-devtools-axi setup hooks

step "Step 16: Google Chrome (for chrome-devtools-axi)"
if have google-chrome || have google-chrome-stable; then skip chrome
elif [ "$(dpkg --print-architecture)" != "amd64" ]; then
  echo "    Chrome .deb is amd64-only; skipping on $(dpkg --print-architecture)"
else
  tmp="$(mktemp -d)"
  wget -nv -O "$tmp/chrome.deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  sudo apt-get install -y "$tmp/chrome.deb"
  rm -rf "$tmp"
fi

cat <<'EOF'

==> Done.
    - Open a new terminal (or: exec zsh -l) to load everything.
    - One-time logins:  gh auth login   |  claude  |  pi
    - Commit what bootstrap generated/changed:  cd ~/.dotfiles && git status
    - From now on: edit files in ~/.dotfiles, then ./rebuild.sh
EOF
