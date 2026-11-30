#!/usr/bin/env bash
# Phase 0 - the part that needs a WSL restart afterwards.
#   1. /etc/wsl.conf  (systemd on, metadata mounts, no Windows PATH, hostname)
#   2. zsh + plugins from apt, and zsh as the login shell
#
# bootstrap.sh runs this automatically when it's needed, then stops and asks you
# to restart WSL. You can also run it by hand. Safe to re-run.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

echo "==> Phase 0.1: /etc/wsl.conf"
if cmp -s "$DIR/system/wsl.conf" /etc/wsl.conf; then
  echo "    already up to date"
else
  [ -f /etc/wsl.conf ] && sudo cp /etc/wsl.conf "/etc/wsl.conf.bak.$(date +%Y%m%d%H%M%S)"
  sudo install -m 644 "$DIR/system/wsl.conf" /etc/wsl.conf
  echo "    written (previous version backed up next to it, if there was one)"
fi

echo "==> Phase 0.2: zsh + plugins"
sudo apt-get update
sudo apt-get install -y zsh zsh-autosuggestions zsh-syntax-highlighting

ZSH_PATH="$(command -v zsh)"
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH_PATH" ]; then
  sudo chsh -s "$ZSH_PATH" "$USER"
  echo "    login shell set to $ZSH_PATH"
else
  echo "    login shell is already zsh"
fi

# A minimal ~/.zshrc so the first zsh after restart doesn't start the
# zsh-newuser-install wizard. Home Manager replaces it (backed up as
# ~/.zshrc.hm-backup) during bootstrap.sh.
if [ ! -e "$HOME/.zshrc" ]; then
  cat > "$HOME/.zshrc" <<'EOF'
# Temporary - replaced by Home Manager when bootstrap.sh runs.
setopt interactive_comments
PROMPT='%n@%m:%~%# '
export PATH="$HOME/.local/bin:$PATH"
[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ] && . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
EOF
fi

cat <<'EOF'

==> Phase 0 done. WSL must restart for wsl.conf + the new login shell:
      1. Close this terminal.
      2. In Windows PowerShell:   wsl --shutdown
      3. Open Ubuntu again, then:  cd ~/.dotfiles && ./bootstrap.sh
EOF
