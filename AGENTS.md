# Project notes for agents

Deliberate decisions in this repo - do NOT silently revert them:

- Standalone Home Manager, not NixOS-WSL or nix-darwin. The distro is plain Ubuntu, so
  system-level setup (/etc/wsl.conf, apt packages, login shell) is imperative in
  bootstrap.sh + scripts/00-wsl-base.sh. Keep it idempotent: every step must skip what's done.
- CLI packages live in home.packages (pinned by flake.lock). Brewfile is only for tools
  not in nixpkgs. Don't list the same tool in both: brew's bin comes first on PATH and would shadow Nix.
- Home Manager owns ~/.zshrc. Installers must not edit it (nvm: PROFILE=/dev/null,
  uv: UV_NO_MODIFY_PATH=1). Add shell init to programs.zsh.initContent in home.nix.
- WezTerm runs on Windows and can't follow WSL symlinks, so wezterm.lua is *copied* to
  the Windows profile by a home.activation step, not symlinked.
- Brewfile is not auto-cleaned. Cleanup is a manual
  `brew bundle cleanup` on purpose.

## Maintaining this file

Keep entries useful to almost every future agent session here. Prefer rewriting over appending.
