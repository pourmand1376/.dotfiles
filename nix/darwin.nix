# macOS system config (nix-darwin). Applied with ./apply.sh (darwin-rebuild switch).
{ config, pkgs, ... }:
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 7;
  # The same configuration is used on Macs whose local account may be
  # `amir` or `amirpourmand`. apply.sh supplies this before sudo activation.
  system.primaryUser = builtins.getEnv "NIX_PRIMARY_USER";

  # Determinate Nix manages the nix daemon and /etc/nix/nix.conf
  nix.enable = false;

  # fish needs this: it does not read /etc/zshrc, so without it the nix PATH
  # (/run/current-system/sw/bin) is missing. Also adds fish to /etc/shells.
  programs.fish.enable = true;

  # CLI tools -> /run/current-system/sw/bin, GUI apps -> /Applications/Nix Apps
  environment.systemPackages =
    import ./packages.nix pkgs
    ++ (with pkgs; [
      iina
      keka
      keycastr
      macshot
      mos
      wezterm # binary-cached; keeps clang in its runtime closure (~1.4 GB total, mostly shared)
    ]);

  # fonts -> /Library/Fonts/Nix Fonts
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.meslo-lg
    nerd-fonts.symbols-only
    (noto-fonts.override { variants = [ "NotoSansArabic" ]; })
  ];

  # ---------------------------------------------------------------- Homebrew
  # nix-darwin writes a Brewfile from this and runs `brew bundle` on switch.
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false; # `./apply.sh update` runs brew update/upgrade
      upgrade = false;
      cleanup = "none"; # unlisted brew apps are left alone
    };

    taps = [
      "fieldwork-ai/tap"
      "ankitpokhrel/jira-cli"
      {
        name = "asmvik/formulae";
        clone_target = "https://github.com/asmvik/homebrew-formulae.git";
      }
      "atlassian/acli"
      "nikitabobko/tap"
      "tw93/tap"
      # "y3owk1n/tap" # disabled: neru cask configuration is invalid
    ];

    # formulae nixpkgs can't provide on macOS
    brews = [
      "coder" # nixpkgs has no cached build
      "atlassian/acli/acli" # nixpkgs: not available on aarch64-darwin
      {
        name = "fieldwork-ai/tap/lighter"; # installs the Docker CLI as a dependency
        conflicts_with = [ "docker-for-apple-container" ];
      }
      "docker-compose"
      "docker-credential-helper" # macOS Keychain backend for Docker's osxkeychain credsStore
      "mole" # nixpkgs `mole-cleaner` lags brew (1.46 vs 1.55); nixpkgs `mole` is a different tool
      "wtfutil" # nixpkgs: not available on aarch64-darwin
      "mas" # used by brew bundle to install masApps below
      "gemini-cli" # nixpkgs marks it for removal
      "fastfetch" # nix build pulls in ~1 GB of compiler toolchain
      "rtk" # bottled; nixpkgs build is unfree, uncached, compiled locally
    ];

    # GUI apps nixpkgs lacks, ships older, or that install system drivers/helpers
    casks = [
      "codex" # nix build is ~200 MB bigger than the cask
      "omniwm"
      "hammerspoon" # not in nixpkgs
      "karabiner-elements" # installs a DriverKit system extension
      "keyclu" # not in nixpkgs
      # "y3owk1n/tap/neru" # disabled: cask configuration is invalid
      "pearcleaner" # not in nixpkgs
      "raycast" # own updater
      "visual-studio-code" # needed by the vscode extension lines below
      "macpacker"
    ];

    # App Store (needs you signed in to the App Store; installs only apps your Apple ID already has).
    # Only when apply.sh was answered "yes" (NIX_MAS_APPS=1); skipping never uninstalls them.
    masApps =
      if builtins.getEnv "NIX_MAS_APPS" == "1" then
        {
          "TickTick" = 966085870;
          "Roozegar" = 1171425651;
          "Windows App" = 1295203466;
          "Tacque" = 6778518424;
        }
      else
        { };

    # Brewfile lines nix-darwin has no option for
    extraConfig = ''
      vscode "anthropic.claude-code"
      vscode "esbenp.prettier-vscode"
      vscode "google.geminicodeassist"
      vscode "inferrinizzard.prettier-sql-vscode"
      vscode "ms-python.black-formatter"
      vscode "ms-python.debugpy"
      vscode "ms-python.isort"
      vscode "ms-python.python"
      vscode "ms-python.vscode-pylance"
      vscode "ms-python.vscode-python-envs"
      vscode "ms-toolsai.jupyter"
      vscode "ms-toolsai.jupyter-keymap"
      vscode "ms-toolsai.jupyter-renderers"
      vscode "ms-toolsai.vscode-jupyter-cell-tags"
      vscode "ms-toolsai.vscode-jupyter-slideshow"
      vscode "ms-vscode-remote.remote-ssh"
      vscode "ms-vscode-remote.remote-ssh-edit"
      vscode "ms-vscode.live-server"
      vscode "ms-vscode.makefile-tools"
      vscode "ms-vscode.remote-explorer"
      uv "gitlab-mr-mcp"
    '';
  };

  # ---------------------------------------------------------- macOS settings
  # (was macbook/defaults.sh and macbook/dockutils.sh)
  system.defaults = {
    dock = {
      orientation = "left";
      autohide = true;
      show-recents = false;
      wvous-tl-corner = 2; # top-left: Mission Control
      wvous-tr-corner = 12; # top-right: Notification Center
      wvous-bl-corner = 1; # bottom-left: disabled
      wvous-br-corner = 1; # bottom-right: disabled
      persistent-apps = [
        "/System/Applications/Apps.app"
        "/System/Applications/Mail.app"
        "/Applications/Discord.app"
        "/Applications/TickTick.app"
        "/System/Applications/Calendar.app"
        "/Applications/Obsidian.app"
        "/Applications/Google Chrome.app"
        "/Applications/Microsoft Edge.app"
        "/Applications/Nix Apps/WezTerm.app"
      ];
      # folders/stacks next to the trash; [] = none. Unset would leave whatever is there.
      persistent-others = [
        {
          folder = {
            path = "/Users/${config.system.primaryUser}/Downloads";
            arrangement = "date-modified";
          };
        }
      ];
    };

    finder = {
      QuitMenuItem = true;
      ShowPathbar = true;
      ShowStatusBar = true;
      FXDefaultSearchScope = "SCcf"; # search the current folder
    };

    NSGlobalDomain = {
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
    };

    LaunchServices.LSQuarantine = false; # no "Are you sure you want to open" dialog

    ActivityMonitor = {
      OpenMainWindow = true;
      IconType = 5; # CPU usage in the Dock icon
      SortColumn = "CPUUsage";
      SortDirection = 0;
    };

    # settings nix-darwin has no typed option for
    CustomUserPreferences = {
      "com.apple.dock" = {
        wvous-tl-modifier = 0;
        wvous-tr-modifier = 0;
        wvous-bl-modifier = 0;
        wvous-br-modifier = 0;
      };
      "com.apple.HIToolbox".AppleFnUsageType = 1; # fn key changes input language
      NSGlobalDomain.AppleKeyboardUIMode = 2; # Tab moves focus between controls
      "com.apple.desktopservices".DSDontWriteNetworkStores = true;
      "com.apple.ActivityMonitor".ShowCategory = 0; # all processes
    };
  };

  # Safari Develop menu. Not in CustomUserPreferences: Safari's prefs live in a sandbox
  # container that needs Full Disk Access for the terminal, and a failed write there aborts
  # the whole activation. Here it only warns.
  system.activationScripts.postActivation.text = ''
    safari_write() {
      sudo --user=${config.system.primaryUser} -- defaults write com.apple.Safari "$1" -bool true
    }
    if ! { safari_write IncludeDevelopMenu &&
      safari_write WebKitDeveloperExtrasEnabledPreferenceKey &&
      safari_write com.apple.Safari.ContentPageGroupIdentifier.WebKit2DeveloperExtrasEnabled; } 2>/dev/null; then
      echo >&2 "warning: Safari Develop menu not set (give your terminal Full Disk Access, then nixapply)"
    fi

    # Input source hotkeys: 60 = previous (ctrl+space), 61 = next (option+space).
    # Not in CustomUserPreferences: that rewrites the whole AppleSymbolicHotKeys dict and
    # would wipe every other shortcut; -dict-add only touches these two ids.
    # parameters = (ascii of space, keycode 49, modifier mask: 262144 ctrl / 524288 option)
    input_hotkey() {
      sudo --user=${config.system.primaryUser} -- defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys \
        -dict-add "$1" "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>$2</integer></array><key>type</key><string>standard</string></dict></dict>"
    }
    input_hotkey 60 262144
    input_hotkey 61 524288

    # Notification Center: 163 = native right-side notification panel.
    # Option+M: ASCII m, virtual keycode 46, option modifier mask 524288.
    notification_center_hotkey() {
      sudo --user=${config.system.primaryUser} -- defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys \
        -dict-add 163 "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>109</integer><integer>46</integer><integer>524288</integer></array><key>type</key><string>standard</string></dict></dict>"
    }
    notification_center_hotkey

    # reload shortcuts now instead of at next login
    sudo --user=${config.system.primaryUser} -- /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

  '';
}
