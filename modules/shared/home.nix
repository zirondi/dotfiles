{
  config,
  pkgs,
  lib,
  ...
}:

let
  dotfilesPath = "${config.home.homeDirectory}/dotfiles";
in
{
  home.username = "zirondi";
  home.homeDirectory =
    if pkgs.stdenv.hostPlatform.isDarwin then "/Users/zirondi" else "/home/zirondi";
  home.stateVersion = "24.05";

  home.file = {
    ".config/kitty".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/kitty";
    ".config/nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/nvim";
    ".config/git".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/git";
    ".config/peripherals".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/peripherals";
    ".config/starship.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/starship/starship.toml";

    # Extra files
    ".hushlogin".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/zsh/.hushlogin";
    ".zshrc_essentials".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/zsh/.zshrc_essentials";
    ".ssh/config".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/ssh/config";
    ".config/opencode/opencode.json".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/opencode/opencode.json";
    ".config/opencode/AGENTS.md".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/opencode/AGENTS.md";
    ".config/opencode/agents".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/opencode/agents";
    ".config/rclone/rclone.conf.template".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/rclone/rclone.conf.template";
    ".agents/.skill-lock.json".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/agents/.skill-lock.json";
    ".gemini/config/skills.json".source =
      config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/configs/antigravity/skills.json";
  };

  # Antigravity CLI rewrites its settings.json (model, trusted workspaces), so only the
  # safety keys are enforced here; the delegation policy is in CLAUDE.md and GEMINI.md
  home.activation.antigravitySafety = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="${config.home.homeDirectory}/.gemini/antigravity-cli/settings.json"
    if [ -f "$settings" ]; then
      tmp="$(mktemp)"
      # The read tools are pre-approved: headless --read-only runs cannot
      # answer a permission prompt, and without this they return nothing.
      if ${pkgs.jq}/bin/jq '.toolPermission = "proceed-in-sandbox"
          | .enableTerminalSandbox = true
          | .allowNonWorkspaceAccess = false
          | .permissions.allow = ((.permissions.allow // [])
              + ["read_file(*)", "view_file(*)", "code_search(*)", "list_dir(*)"] | unique)' "$settings" > "$tmp"; then
        cat "$tmp" > "$settings"
      fi
      rm -f "$tmp"
    fi
  '';

  # Claude Code git guardrail (AGENTS.md §1): a PreToolUse hook blocks the git
  # commands that discard work, and push, commit and branch -D ask the user.
  # Merged into the existing settings.json, which Claude Code also writes, so
  # only these keys are touched and re-running it adds nothing twice.
  home.activation.claudeGitGuard = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="${config.home.homeDirectory}/.claude/settings.json"
    guard="${config.home.homeDirectory}/dotfiles/scripts/claude-git-guard.sh"
    if [ -f "$settings" ]; then
      tmp="$(mktemp)"
      if ${pkgs.jq}/bin/jq --arg guard "$guard" '
          .hooks.PreToolUse = ([(.hooks.PreToolUse // [])[]
              | select(([.hooks[]?.command] | index($guard)) == null)]
            + [{matcher: "Bash", hooks: [{type: "command", command: $guard}]}])
          | .permissions.ask = ((.permissions.ask // [])
              + ["Bash(git push:*)", "Bash(git commit:*)", "Bash(git branch -D:*)"] | unique)
        ' "$settings" > "$tmp"; then
        cat "$tmp" > "$settings"
      fi
      rm -f "$tmp"
    fi
  '';

  # Activation script to synchronize AI agent skills via skills.sh if network is reachable
  home.activation.syncSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ -f "${config.home.homeDirectory}/.agents/.skill-lock.json" ] && command -v npx >/dev/null 2>&1; then
      if ${pkgs.curl}/bin/curl -s --connect-timeout 2 https://skills.sh >/dev/null 2>&1; then
        echo "Syncing AI agent skills via skills.sh..."
        npx --yes skills update -g -y >/dev/null 2>&1 || true
      fi
    fi
  '';

  home.packages = with pkgs; [
    nerd-fonts.symbols-only # Kitty's symbol_map for Nerd Font icons (configs/kitty/kitty.conf)
    nerd-fonts.hack # Icons in bars and menus: Hack Nerd Font Propo (configs/design/THEME.md)
    redhat-official-fonts # Desktop text: Red Hat Mono (configs/design/THEME.md)
    nerd-fonts.terminess-ttf
    nerd-fonts.iosevka-term
    nerd-fonts._3270
  ];

  programs.home-manager.enable = true;
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history = {
      size = 10000;
      save = 10000;
      ignoreDups = true;
      share = true;
    };

    # Source our custom configs
    initContent = ''
      source ${dotfilesPath}/configs/zsh/.zshrc
    '';
    profileExtra = ''
      source ${dotfilesPath}/configs/zsh/.zprofile
    '';
  };
}
