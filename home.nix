{ config, lib, pkgs, user, winHome, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
in

{
  home.username = user;
  home.homeDirectory = "/home/${user}";
  home.stateVersion = "25.11"; # set once at first install; don't bump casually

  # Lets `home-manager switch` work after the first bootstrap.
  programs.home-manager.enable = true;

  # CLI tools pinned by flake.lock. Homebrew (Brewfile) is for anything not in
  # nixpkgs; apt (bootstrap.sh) covers the base system.
  home.packages = with pkgs; [
    ripgrep # fast search
    fd # fast find
    fzf # fuzzy finder
    jq # json on the command line
    lazygit
    neovim
    nerd-fonts.hack # for Linux apps only - WezTerm on Windows needs the font installed on Windows
    nixfmt # formatter for these .nix files
  ];
  fonts.fontconfig.enable = true; # make the Nix-installed font visible to fontconfig

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };
  home.sessionPath = [
    "$HOME/.local/bin"
	"${winHome}/AppData/Local/Programs/Microsoft VS Code/bin"
  ];

  # ---------------------------------------------------------------------------
  # zsh. zsh itself + the two plugins are apt packages (scripts/00-wsl-base.sh),
  # so the login shell lives in /etc/shells. Home Manager owns ~/.zshrc.
  # ---------------------------------------------------------------------------
  programs.zsh = {
    enable = true;
    enableCompletion = true; # runs compinit
    history = {
      path = "${config.home.homeDirectory}/.zsh_history";
      size = 10000;
      save = 10000;
      share = true;
      ignoreDups = true;
    };
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      m = "git switch main";
      cc = "claude --dangerously-skip-permissions"; # high-agency shortcut, know what it does
      # appendWindowsPath=false keeps Windows binaries off PATH; call the few we want explicitly
      explorer = "/mnt/c/Windows/explorer.exe";
      dots = "cd ~/.dotfiles";
    };
    initContent = lib.mkMerge [
      (lib.mkOrder 550 ''
        # Before compinit: put Homebrew on PATH and FPATH so its completions load
        [ -x /home/linuxbrew/.linuxbrew/bin/brew ] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
      '')
      ''
        setopt interactive_comments
        PROMPT='%n@%m:%~%# '   # fallback when starship isn't installed yet

        # nvm (installed with PROFILE=/dev/null, so it never edits this file)
        export NVM_DIR="$HOME/.nvm"
        [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
        [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"

        command -v starship >/dev/null && eval "$(starship init zsh)"

        # Grey suggestions from history (accept with right arrow or Ctrl+F) and colored commands
        [ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] && \
          source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
        [ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && \
          source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
        bindkey '^f' autosuggest-accept
      ''
    ];
  };

  # bash stays usable too (bootstrap runs in bash; some tools expect ~/.bashrc)
  programs.bash.enable = true;

  # ---------------------------------------------------------------------------
  # git
  # ---------------------------------------------------------------------------
  programs.git = {
    enable = true;
    settings = {
      user.name = "bagushutomo";
      user.email = "bagus.hutomo@gmail.com";
      core.autocrlf = "input";
      core.editor = "nvim";
      init.defaultBranch = "main";
    };
  };

  # ---------------------------------------------------------------------------
  # Edit-in-place symlinks: the real file stays in this repo.
  # ---------------------------------------------------------------------------
  home.file.".config/nvim".source = link "home/.config/nvim";
  home.file.".config/herdr".source = link "home/.config/herdr";
  home.file.".config/starship.toml".source = link "home/.config/starship.toml";
  home.file.".claude/settings.json".source = link "home/.claude/settings.json";
  home.file.".claude/CLAUDE.md".source = link "home/AGENTS.md";

  # Pi: link only authored files. auth.json, sessions and ~/.pi/agent/extensions
  # (where `herdr integration install pi` writes) stay local and untracked.
  home.file.".pi/agent/settings.json".source = link "home/.pi/agent/settings.json";
  home.file.".pi/agent/themes".source = link "home/.pi/agent/themes";
  home.file.".pi/agent/AGENTS.md".source = link "home/AGENTS.md";

  # ---------------------------------------------------------------------------
  # WezTerm runs on Windows, which can't follow a WSL symlink. Copy the config
  # into the Windows profile on every switch instead (C:\Users\<you>\.wezterm.lua).
  # ---------------------------------------------------------------------------
  home.activation.weztermWindowsConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -d "${winHome}" ]; then
      run install -m 644 "${dotfiles}/home/.config/wezterm/wezterm.lua" "${winHome}/.wezterm.lua"
    else
      warnEcho "${winHome} not found - skipped copying wezterm.lua to Windows"
    fi
  '';
}
