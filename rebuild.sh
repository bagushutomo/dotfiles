#!/usr/bin/env bash
# Re-apply the config after the first bootstrap. Run after every edit to
# flake.nix, home.nix, Brewfile or wezterm.lua. (Files that are symlinked -
# nvim, herdr, starship, claude/pi settings - take effect without a rebuild.)
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ln -sfn "$DIR" "$HOME/.dotfiles" 2>/dev/null || true

USER_NAME="$(sed -nE 's/^[[:space:]]*user = "([^"]+)";.*/\1/p' "$DIR/flake.nix" | head -n1)"
HOST_NAME="$(sed -nE 's/^[[:space:]]*host = "([^"]+)";.*/\1/p' "$DIR/flake.nix" | head -n1)"

# Unique backup suffix: HM refuses to overwrite an existing backup file.
home-manager switch -b "hm-backup-$(date +%Y%m%d%H%M%S)" --flake "$HOME/.dotfiles#${USER_NAME}@${HOST_NAME}"

if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  brew bundle --file="$DIR/Brewfile"
fi
