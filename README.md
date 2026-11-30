# dotfiles


My personal WSL dev setup, managed with Determinate Nix and Home Manager. One repo, one command, and a fresh machine configured the same way every time

## Before you start (Windows side, once)

1. Install WSL + Ubuntu (PowerShell as admin): `wsl --install -d Ubuntu`.
   When Ubuntu asks for a UNIX username, use your <username>.
2. Install WezTerm on Windows (`winget install wez.wezterm`).
3. Install **Hack Nerd Font** on Windows (download from nerdfonts.com, select all `.ttf`, right-click -> Install).
   Without it WezTerm falls back to its bundled font; icons in the starship prompt still render.

## Fresh-machine setup

```sh
git clone https://github.com/<you>/dotfiles.git ~/dotfiles
cd ~/dotfiles
chmod +x bootstrap.sh rebuild.sh scripts/*.sh
./bootstrap.sh
```

**Run 1** links the repo to `~/.dotfiles`, checks `user`/`host` in `flake.nix`, then runs
`scripts/00-wsl-base.sh`: writes `/etc/wsl.conf` (systemd, metadata mounts, no Windows PATH,
hostname `ocean`), installs zsh + plugins, makes zsh the login shell. Then it stops.

Restart WSL from PowerShell: `wsl --shutdown`, open Ubuntu again.

**Run 2** (`cd ~/.dotfiles && ./bootstrap.sh`) does everything else, in order:

| Step | What                                                                                   |
| ---- | -------------------------------------------------------------------------------------- |
| 3    | apt: git curl wget jq python3 tmux build-essential procps file unzip ca-certificates    |
| 4    | Determinate Nix (works because systemd is now on)                                       |
| 5    | Starship to `~/.local/bin`; generates `home/.config/starship.toml` if missing            |
| 6    | Home Manager switch: packages (ripgrep, fd, fzf, jq, lazygit, neovim, Hack Nerd Font), `.zshrc`, git identity, symlinks, WezTerm config to Windows |
| 7    | Homebrew + `brew bundle` (`Brewfile`, for tools not in nixpkgs)                          |
| 8    | GitHub CLI (apt repo)                                                                  |
| 9    | nvm + Node LTS                                                                         |
| 10   | Claude Code                                                                            |
| 11   | uv (for Blender MCP)                                                                   |
| 12   | npm: Pi coding agent, gh-axi, chrome-devtools-axi, quota-axi, lavish-axi, backpass     |
| 13   | Herdr + `herdr integration install pi` / `claude`                                      |
| 14   | treehouse, no-mistakes                                                                 |
| 15   | `gh-axi setup hooks`, `chrome-devtools-axi setup hooks`                                 |
| 16   | Google Chrome (.deb)                                                                   |

Then: `exec zsh -l`, and log in once to `gh auth login`, `claude`, `pi`.

**Commit after the first run.** Bootstrap creates `flake.lock` (pins nixpkgs + Home Manager),
generates `home/.config/starship.toml`, and the herdr / axi hook installers write into
`home/.claude/settings.json` through its symlink. Commit all of that so the next machine
reproduces exactly this state: `cd ~/.dotfiles && git add -A && git commit`.

## Daily use

Edit files in `~/.dotfiles`, then:

```sh
./rebuild.sh
```

- Symlinked files (nvim, herdr, starship, Claude + Pi settings, `home/AGENTS.md`) are live - no rebuild needed.
- `home.nix`, `flake.nix`, `Brewfile` and `wezterm.lua` need `./rebuild.sh`.
  Edit `wezterm.lua` in the repo, not on the Windows side - the copy there is overwritten on each rebuild.
- New CLI tool? Add it to `home.packages` in `home.nix` (or `Brewfile` if it isn't in nixpkgs), then `./rebuild.sh`.
- Update pinned Nix inputs: `nix flake update && ./rebuild.sh`, then commit `flake.lock`.

Validate without applying:

```sh
nix flake check --no-build
nix build '.#homeConfigurations."<username>@<hostname>".activationPackage' --dry-run #example: mario@ubuntu
```

## Make it yours / changing machines

All in the `let` block of `flake.nix`:

- `user` - Linux username <username> (bootstrap offers to rewrite it if `whoami` differs).
- `host` - also set <hostname> in `system/wsl.conf` to match.
- `winHome` - your Windows profile as seen from WSL (`/mnt/c/Users/<name>`), where `.wezterm.lua` goes.

## Repo tour

- `flake.nix` - entry point: inputs (nixpkgs 26.05, home-manager 26.05), user/host/winHome.
- `home.nix` - zsh, git, PATH, symlinks into `home/`, WezTerm copy.
- `Brewfile` - Homebrew packages not available in nixpkgs.
- `bootstrap.sh` - fresh machine -> full setup (two runs around a WSL restart).
- `scripts/00-wsl-base.sh` - wsl.conf + zsh (the restart-requiring part).
- `rebuild.sh` - re-apply after edits.
- `system/wsl.conf` - source for `/etc/wsl.conf`.
- `home/` - real config files, symlinked into `~` (or copied, for WezTerm).
- `home/AGENTS.md` - global agent instructions for Claude Code and Pi.

## Gotchas

- `cc` alias = `claude --dangerously-skip-permissions`. Know what it does.
- Some apps save settings by replacing the file, which turns a symlink into a regular file.
  `rebuild.sh` backs it up as `*.hm-backup-<timestamp>` and restores the link; check `git diff` if a setting seems lost.
- nvim's first launch bootstraps lazy.nvim and needs network once.
