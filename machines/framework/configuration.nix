# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

let
  luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;

  cursor = {
    theme = "Adwaita";
    size = 26;
  };
  screenshot = {
    directory = "~/Pictures/Screenshots";
    filename = "Screenshot from %Y-%m-%d %H-%M-%S";
  };
  umbrielScreenshot = mode: builtins.toJSON (
    "spawn noctalia msg screenshot-${mode} --save-to-file --copy-to-clipboard --no-annotate --format png --no-append-mode-suffix "
    + "--directory ${lib.escapeShellArg screenshot.directory} --filename-pattern ${lib.escapeShellArg screenshot.filename}"
  );

  ghosttyWithSimpleIme = pkgs.symlinkJoin {
    name = "ghostty-with-simple-ime";
    paths = [ pkgs.ghostty ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/ghostty"
      makeWrapper ${pkgs.ghostty}/bin/ghostty "$out/bin/ghostty" \
        --set GTK_IM_MODULE simple
    '';
  };
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./niri.nix
      ../../modules/dotfiles.nix
    ];

  _module.args.frameworkScreenshot = screenshot;

  environment.sessionVariables = {
    XCURSOR_THEME = cursor.theme;
    XCURSOR_SIZE = toString cursor.size;
  };

  programs.dconf = {
    enable = true;
    profiles.user.databases = [{
      settings."org/gnome/desktop/interface" = {
        cursor-theme = cursor.theme;
        cursor-size = lib.gvariant.mkInt32 cursor.size;
      };
    }];
  };

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Hibernation support
  boot.resumeDevice = "/dev/disk/by-uuid/9152d066-aff6-490f-b831-d727c26b82aa";
  boot.kernelParams = [ "resume_offset=5889077" ];

  # Swapfile configuration for hibernation (96GB for full RAM)
  swapDevices = [{
    device = "/swap/swapfile";
    size = 96 * 1024; # 96GB in MB
  }];

  networking.hostName = "framework"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "Europe/Stockholm";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n = {
    defaultLocale = "en_US.UTF-8";
    #console.keyMap = "sv-latin1";
  };
  console = {
    font = "Lat2-Terminus16";
    keyMap = "sv-latin1";
    #useXkbConfig = true; # use xkb.options in tty.
  };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;


  # Enable the GNOME Desktop Environment.
  # services.xserver.displayManager.gdm.enable = true;
  # services.xserver.desktopManager.gnome.enable = true;


  # Configure keymap in X11/Wayland
  services.xserver.xkb.layout = "se";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  # OR
  # Enable common container config files in /etc/containers
  virtualisation.containers.enable = true;
  virtualisation = {
    podman = {
      enable = true;
      # Create a `docker` alias for podman, to use it as a drop-in replacement
      dockerCompat = true;
      # Required for containers under podman-compose to be able to talk to each other.
      defaultNetwork.settings.dns_enabled = true;
    };
  };
  services = {
    # GeForce NOW's official Linux client is distributed as a Flatpak.
    flatpak.enable = true;
    fwupd.enable = true;
    #udev.packages = [ pkgs.yubikey-personalization ];
    pcscd.enable = true;
    udev.extraRules = ''
      # Lock screen when YubiKey is removed
      ACTION=="remove", ENV{ID_VENDOR_ID}=="1050", ENV{ID_MODEL_ID}=="0407", RUN+="${pkgs.systemd}/bin/loginctl lock-sessions"
    '';
    logind = {
      settings = {
        Login = {
          HandleLidSwitchDocked = "ignore";
          HandleLidSwitch = "suspend";
          HandleLidSwitchExternalPower = "lock";
        };
      };
    };
    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      # Enable WirePlumber for session management
      wireplumber.enable = true;
    };
    # Use auto-cpufreq for power management.
    power-profiles-daemon.enable = false;
    upower.enable = true; # required by noctalia v5
    auto-cpufreq = {
      enable = true;
      settings = {
        battery = {
          governor = "powersave";
          turbo = "auto";
        };
        charger = {
          governor = "performance";
          turbo = "auto";
        };
      };
    };
    gnome.gnome-keyring.enable = true;
    gvfs.enable = true;
    displayManager.noctalia-greeter = {
      enable = true;
      settings.keyboard.layout = config.services.xserver.xkb.layout;
    };
    # Pass the NixOS session directory as the upstream module does.
    # https://github.com/NixOS/nixpkgs/issues/582861
    greetd.settings.default_session.command =
      "${lib.getExe' pkgs.coreutils "env"} XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share "
      + lib.getExe' config.services.displayManager.noctalia-greeter.package "noctalia-greeter-session";
  };

  xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
      xdg-desktop-portal-wlr
      luciole
    ];
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  security =  {
    polkit.enable = true;
    # Using standard password authentication for login and sudo
    # YubiKey is used for corporate resources via PKCS11/PIV
    tpm2.enable = true;
  };
  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.rickard = {
    isNormalUser = true;
    extraGroups = [ "podman" "networkmanager" "wheel" ]; # Enable 'sudo' for the user.
    createHome = true;
    shell = pkgs.fish;
  };

  # programs.firefox.enable = true;
  programs = {
    hyprlock.enable = true;
    waybar.enable = false;
    fish.enable = true;
    starship.enable = true;
    umbriel.enable = true;
    nix-ld.enable= true;
  };

  environment.etc."xdg/umbriel/config.toml".text = ''
    [general]
    autostart = ["noctalia"]

    [events]
    lid_close = "umbriel msg output-disable eDP-1"
    lid_open = "umbriel msg output-enable eDP-1"

    [output.eDP-1]
    mode = "2880x1920@120.000"
    scale = 2.0

    # Match the external displays by identity so the settings follow the dock port.
    [output."Dell Inc. DELL U3225QE 66Z0MJ4"]
    enabled = true
    mode = "3840x2160@120.000"
    scale = 1.0
    position = [0, 0]

    [output."NEC Corporation EA275UHD 66000237NB"]
    enabled = true
    mode = "3840x2160@30.000"
    scale = 1.0
    position = [-3840, 0]
    focus_at_startup = true

    [input.keyboard]
    layout = "${config.services.xserver.xkb.layout}"
    numlock_toggle = true

    [input.touchpad]
    natural_scroll = true
    sensitivity = 0.2
    click_method = "clickfinger"
    scroll_factor = 1.0

    [input.mouse]
    natural_scroll = true

    [input.cursor]
    theme = ${builtins.toJSON cursor.theme}
    size = ${toString cursor.size}

    [layout]
    mode = "scrolling"
    gap = 8

    [layout.scrolling]
    default_extent_fraction = 0.5
    center_focused = "never"
    center_underfull_strip = false

    [keybinds]
    "Mod+Return" = { action = "spawn ghostty", repeat = false }
    "Mod+D" = { action = "spawn noctalia msg panel-toggle launcher", repeat = false }
    "Mod+P" = { action = "spawn noctalia msg panel-toggle session", repeat = false }
    "Mod+Shift+C" = { action = "spawn noctalia msg panel-toggle control-center", repeat = false }
    "Mod+Alt+L" = { action = "spawn noctalia msg session lock", repeat = false }
    "Mod+Shift+Slash" = "cheatsheet-toggle"
    "Mod+Escape" = { action = "shortcuts-inhibit-toggle", allow_when_inhibited = true, repeat = false }
    "Mod+Shift+E" = { action = "session-quit", repeat = false }

    "Mod+O" = { action = "overview-toggle", repeat = false }
    "Mod+Q" = { action = "window-close", repeat = false }
    "Mod+C" = "column-center"
    "Mod+F" = { action = "window-toggle-maximize", repeat = false }
    "Mod+Shift+F" = { action = "window-toggle-fullscreen", repeat = false }
    "Mod+R" = "window-cycle-primary-extent"
    "Mod+Alt+Space" = { repeat = false, action = """
      spawn umbriel msg workspace-set-layout toggle scrolling dwindle master stacking &&
      layout=$(umbriel workspaces --json | jq -er 'first(.[] | select(.focused) | .layout) | (.[0:1] | ascii_upcase) + .[1:]') &&
      noctalia msg osd-show layout-grid \"Layout: $layout\"
      """ }
    "Mod+Alt+T" = { action = "layout-toggle-split", repeat = false }
    "Mod+Comma" = { action = "window-consume-from-right", repeat = false }
    "Mod+Period" = { action = "window-consume-or-expel-right", repeat = false }
    "Mod+V" = { action = "window-toggle-floating", repeat = false }
    "Mod+W" = { action = "column-toggle-tabbed", repeat = false }

    "Mod+Left" = "window-focus-left"
    "Mod+Down" = "window-focus-down"
    "Mod+Up" = "window-focus-up"
    "Mod+Right" = "window-focus-right"
    "Mod+H" = "window-focus-left"
    "Mod+J" = "window-focus-down"
    "Mod+K" = "window-focus-up"
    "Mod+L" = "window-focus-right"
    "Mod+Ctrl+H" = "column-move-left"
    "Mod+Ctrl+J" = "window-move-down"
    "Mod+Ctrl+K" = "window-move-up"
    "Mod+Ctrl+L" = "column-move-right"
    "Mod+Shift+H" = "output-focus-left"
    "Mod+Shift+J" = "output-focus-down"
    "Mod+Shift+K" = "output-focus-up"
    "Mod+Shift+L" = "output-focus-right"
    "Mod+Shift+Ctrl+H" = "column-move-to-output-left"
    "Mod+Shift+Ctrl+J" = "column-move-to-output-down"
    "Mod+Shift+Ctrl+K" = "column-move-to-output-up"
    "Mod+Shift+Ctrl+L" = "column-move-to-output-right"
    "Mod+U" = "workspace-next"
    "Mod+I" = "workspace-previous"
    "Mod+Page_Down" = "workspace-next"
    "Mod+Page_Up" = "workspace-previous"
    "Mod+Ctrl+U" = "column-move-to-workspace-next"
    "Mod+Ctrl+I" = "column-move-to-workspace-previous"
    "Mod+Tab" = "workspace-focus-last"
    "Mod+1" = { action = "workspace-switch 1", repeat = false }
    "Mod+2" = { action = "workspace-switch 2", repeat = false }
    "Mod+3" = { action = "workspace-switch 3", repeat = false }
    "Mod+4" = { action = "workspace-switch 4", repeat = false }
    "Mod+5" = { action = "workspace-switch 5", repeat = false }
    "Mod+6" = { action = "workspace-switch 6", repeat = false }
    "Mod+7" = { action = "workspace-switch 7", repeat = false }
    "Mod+8" = { action = "workspace-switch 8", repeat = false }
    "Mod+9" = { action = "workspace-switch 9", repeat = false }
    "Mod+Ctrl+1" = { action = "window-move-to-workspace 1", repeat = false }
    "Mod+Ctrl+2" = { action = "window-move-to-workspace 2", repeat = false }
    "Mod+Ctrl+3" = { action = "window-move-to-workspace 3", repeat = false }
    "Mod+Ctrl+4" = { action = "window-move-to-workspace 4", repeat = false }
    "Mod+Ctrl+5" = { action = "window-move-to-workspace 5", repeat = false }
    "Mod+Ctrl+6" = { action = "window-move-to-workspace 6", repeat = false }
    "Mod+Ctrl+7" = { action = "window-move-to-workspace 7", repeat = false }
    "Mod+Ctrl+8" = { action = "window-move-to-workspace 8", repeat = false }
    "Mod+Ctrl+9" = { action = "window-move-to-workspace 9", repeat = false }

    "Print" = { action = ${umbrielScreenshot "region"}, repeat = false }
    "Ctrl+Print" = { action = ${umbrielScreenshot "fullscreen"}, repeat = false }
    "Alt+Print" = { action = ${umbrielScreenshot "window"}, repeat = false }

    "XF86AudioRaiseVolume" = { action = "spawn noctalia msg volume-up", allow_when_locked = true }
    "XF86AudioLowerVolume" = { action = "spawn noctalia msg volume-down", allow_when_locked = true }
    "XF86AudioMute" = { action = "spawn noctalia msg volume-mute", allow_when_locked = true, repeat = false }
    "XF86AudioMicMute" = { action = "spawn noctalia msg mic-mute", allow_when_locked = true, repeat = false }
    "XF86AudioPrev" = { action = "spawn noctalia msg media previous", allow_when_locked = true, repeat = false }
    "XF86AudioPlay" = { action = "spawn noctalia msg media toggle", allow_when_locked = true, repeat = false }
    "XF86AudioNext" = { action = "spawn noctalia msg media next", allow_when_locked = true, repeat = false }
    "XF86MonBrightnessUp" = { action = "spawn noctalia msg brightness-up", allow_when_locked = true }
    "XF86MonBrightnessDown" = { action = "spawn noctalia msg brightness-down", allow_when_locked = true }
  '';

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
    helix # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    fastfetch
    bubblewrap
    git
    jq
    kitty
    firefox
    google-chrome
    fuzzel
    swaylock
    #swaynotificationcenter
    swayidle
    wlogout
    fishPlugins.done
    fishPlugins.fzf-fish
    fishPlugins.forgit
    fishPlugins.hydro
    fishPlugins.plugin-git
    fzf
    fishPlugins.grc
    grc
    pavucontrol # PulseAudio Volume Control
    pamixer # Command-line mixer for PulseAudio
    bluez # Bluetooth support
    bluez-tools # Bluetooth tools
    bluetuith # Modern TUI Bluetooth manager
    #code-cursor
    inotify-tools
    psmisc
    tpm2-tools
    tpm2-tss
    starship
    #hyprshot
    #hyprpaper
    #hyprpanel
    #hyprsunset
    brightnessctl
    inputs.matugen.packages.${pkgs.stdenv.hostPlatform.system}.default # Material You color generation
    #hyprshell
    wl-clipboard
    cliphist
    nodejs
    inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.rex.packages.${pkgs.stdenv.hostPlatform.system}.default
    (pkgs.callPackage ../../packages/herdr-core.nix { })
    (pkgs.callPackage ../../packages/herdr-app.nix { })
    inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.devenv.packages.${pkgs.stdenv.hostPlatform.system}.devenv
    # inputs.swww.packages.${pkgs.stdenv.hostPlatform.system}.swww  # Commented out - not using swww
    ghosttyWithSimpleIme
    xwayland-satellite
    niriswitcher
    pwvucontrol
    yubioath-flutter
    opensc
    yubico-piv-tool
    yubikey-manager
    gcalcli # Google Calendar CLI
    libnotify # Desktop notifications (provides notify-send)
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    luciole
    bazaar
    #inputs.ghostty.packages.${pkgs.stdenv.hostPlatform.system}.default
    podman-compose
    opencode
    gnupg
    ripgrep
    gh
    mcp-nixos
    vscode
    python3
    obsidian
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  # Fix headphone jack audio - disable auto-mute
  systemd.services.disable-audio-auto-mute = {
    description = "Disable audio auto-mute for headphone jack";
    wantedBy = [ "sound.target" ];
    after = [ "sound.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.alsa-utils}/bin/amixer -c 1 sset 'Auto-Mute Mode' 'Disabled'";
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;
  nix = {
    settings = {
      trusted-users = [ "root" "rickard" ];
      experimental-features = [ "nix-command" "flakes" ];
      extra-substituters = [
        "https://noctalia.cachix.org"
        "https://devenv.cachix.org"
        "https://cachix.cachix.org"
        "https://herdr.cachix.org"
      ];
      extra-trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
        "cachix.cachix.org-1:eWNHQldwUO7G2VkjpnjDbWwy4KQ/HNxht7H4SSoMckM="
        "herdr.cachix.org-1:3nH7IStRsS0ASfdonA0DCRR2ZrSCeWitZ7Kwew0cR4I="
        # Herdr also serves packages signed by nix-community.
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 7d"; };
  };
  nixpkgs.config.allowUnfree = true;
  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?
  system.autoUpgrade.enable = false;
}
