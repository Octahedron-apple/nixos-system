# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running 'nixos-help').

{ config, pkgs, ... }:

{
  # ===========================================================================
  # IMPORTS
  # ===========================================================================

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    <home-manager/nixos>
  ];


  # ===========================================================================
  # BOOT
  # ===========================================================================

  boot.loader = {
    efi.canTouchEfiVariables    = true;
    systemd-boot.enable          = true;
    systemd-boot.configurationLimit = 1;
  };

  boot.initrd.compressor = "gzip -9";
  boot.extraModprobeConfig = ''
  options iwlwifi power_save=0 d0i3_disable=1
  options iwlmvm power_scheme=1
'';


  # ===========================================================================
  # NETWORKING
  # ===========================================================================

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  networking.networkmanager = {
    enable = true;
    # Disable NetworkManager's Wi-Fi power saving
    wifi.powersave = false;
  };
  


  # ===========================================================================
  # GPU / NVIDIA
  # ===========================================================================

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # Modesetting is required for most modern setups
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend issues.
    powerManagement.enable      = false;
    # Fine-grained power management. Turns off GPU when not in use.
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with nouveau).
    # Only available for Driver 515.43.04+ and Turing architecture or newer
    # (GTX 16xx, RTX 20xx+).
    open = false;

    # Enable the Nvidia settings menu (accessible via `nvidia-settings`)
    nvidiaSettings = true;

    # Select the appropriate driver version for your specific GPU
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };


  # ===========================================================================
  # POWER MANAGEMENT
  # ===========================================================================

  # Explicitly disable PPD to resolve the conflict with TLP
  services.power-profiles-daemon.enable = true;

  services.tlp = {
    enable = false;
    settings = {
      # If you use TLP for battery management, force radios to stay on
      WIFI_PWR_ON_AC  = "off";
      WIFI_PWR_ON_BAT = "off";
      USB_AUTOSUSPEND = 0;
    };
  };

  services.logind = {
    lidSwitch              = "lock";
    # Apply the same behavior when plugged into power
    lidSwitchExternalPower = "lock";
    # Apply the same behavior when an external monitor is connected
    lidSwitchDocked        = "lock";
  };



  # ===========================================================================
  # LOCALE & TIME
  # ===========================================================================

  time.timeZone = "Asia/Kolkata";

  i18n.defaultLocale = "en_IN";

  i18n.extraLocaleSettings = {
    LC_ADDRESS        = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT    = "en_IN";
    LC_MONETARY       = "en_IN";
    LC_NAME           = "en_IN";
    LC_NUMERIC        = "en_IN";
    LC_PAPER          = "en_IN";
    LC_TELEPHONE      = "en_IN";
    LC_TIME           = "en_IN";
  };


  # ===========================================================================
  # DESKTOP ENVIRONMENT (X11 + GNOME)
  # ===========================================================================

  # Enable the X11 windowing system.
  services.xserver = {
    enable = true;

    # Enable the GNOME Desktop Environment.
    displayManager.gdm.enable      = true;
    desktopManager.gnome.enable    = true;

    # Configure keymap in X11
    xkb = {
      layout  = "us";
      variant = "";
    };
  };
	environment.profiles = [ "$HOME/.nix-profile" ];

  # ===========================================================================
  # AUDIO (PipeWire)
  # ===========================================================================

  # Disable PulseAudio in favour of PipeWire
  services.pulseaudio.enable = false;
  security.rtkit.enable      = true;

  services.pipewire = {
    enable            = true;
    alsa.enable       = true;
    alsa.support32Bit = true;
    pulse.enable      = true;
    # If you want to use JACK applications, uncomment this:
    #jack.enable = true;

    # Use the example session manager (no others are packaged yet so this is
    # enabled by default; no need to redefine it in your config for now).
    #media-session.enable = true;
  };


  # ===========================================================================
  # PRINTING
  # ===========================================================================

  # Enable CUPS to print documents.
  services.printing.enable = true;


  # ===========================================================================
  # AI / OLLAMA
  # ===========================================================================

  services.ollama = {
    enable  = true;
    package = pkgs.ollama-cuda;
  };


  # ===========================================================================
  # NIX SETTINGS
  # ===========================================================================

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Copy the running configuration into /run/current-system/configuration.nix
  system.copySystemConfiguration = true;

  # Enable touchpad support (enabled by default in most desktopManagers).
  # services.xserver.libinput.enable = true;


  # ===========================================================================
  # NIX-LD (run unpatched dynamic binaries)
  # ===========================================================================

  programs.nix-ld = {
    enable = true;
    # Add common missing dynamic libraries that unpatched binaries usually look for
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      zstd
      glib
      util-linux
      stdenv.cc.cc.lib # Provides libstdc++.so.6
      zlib
      # Add more libraries here if your specific binary complains about
      # missing .so files
    ];
  };

  # Creates virtual paths for standard shebangs like #!/bin/bash or /usr/bin/env
  services.envfs.enable = true;


  # ===========================================================================
  # SYSTEM PACKAGES
  # ===========================================================================

  environment.systemPackages = with pkgs; [
    # Editors
    vim    # Do not forget to add an editor to edit configuration.nix!
           # (Nano is also installed by default.)
    micro
    emacs
    ryzenadj
    power-profiles-daemon

    # Shell / system utilities
    wget
    coreutils
    ripgrep
    htop
    fastfetch
    gh

    # Emulator
    xemu
    extract-xiso
    

    # GNOME extras
    gnome-tweaks

    # GPU monitoring
    nvtopPackages.full

    # Scripting / runtimes
    python3

    # Java (default OpenJDK; use openjdk17 / openjdk21 for a specific version)
    jdk

    # Build essentials equivalents
    gcc
    gnumake
    binutils
    pkg-config
    # Office Suite
    libreoffice-fresh

    # Spell checking dependencies
    hunspell
    hunspellDicts.en_US-large
  ];
  # to get Logseq to work
  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];
  virtualisation.docker.enable = true;

  environment.shellAliases = {
    # ── NixOS Management ────────────────────────────────────────────────────
    nix-switch  = "sudo nixos-rebuild switch";
    nix-boot    = "sudo nixos-rebuild boot";
    nix-test    = "sudo nixos-rebuild test";   # Tests config without making it the default boot
    nix-edit    = "sudo gnome-text-editor /etc/nixos/configuration.nix"; # Replace 'micro' with your editor of choice
    nix-update  = "sudo nix-channel --update && sudo nixos-rebuild switch";
    sysgit = "sudo git -C /etc/nixos";
    # Nix maintenance — garbage collection to free up space
    nix-clean   = "sudo nix-env --delete-generations old && sudo nix-store --gc && sudo nix-store --optimize";

    # ── Python & Java Dev ────────────────────────────────────────────────────
    py       = "python3";
    pypack   = "pip list";
    pyserv   = "python3 -m http.server 8080";  # Instantly spin up a local web server
    jcompile = "javac";
    jrun     = "java";

    # ── Build Essentials & Compiling ─────────────────────────────────────────
    gbuild = "gcc -Wall -Wextra -O2";  # Standard compiler flags for quick C builds
    m      = "make";

    # ── Quality of Life ───────────────────────────────────────────────────────
    ".."   = "cd ..";
    "..."  = "cd ../..";
    ll     = "ls -lha --color=auto";
    grep   = "grep --color=auto";

    # ── Misc ──────────────────────────────────────────────────────────────────
    comfy  = "nix run github:utensils/comfyui-nix";
    #
    # Quick switch
  hms = "home-manager switch";
  
  # Build and view the result link without activating
  hmb = "home-manager build";
  
  # See what's new after an update
  hmn = "home-manager news";
  
  # List all your previous home generations
  hmg = "home-manager generations";
  
  # Edit your home configuration quickly (adjust path/editor to your setup)
  hme = "gnome-text-editor ~/.config/home-manager/home.nix";
  };


  # ===========================================================================
  # PROGRAMS
  # ===========================================================================

  # Install Firefox.
  programs.firefox.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };


  # ===========================================================================
  # SERVICES (MISC)
  # ===========================================================================

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;


  # ===========================================================================
  # USERS
  # ===========================================================================

  users.users."dev" = {
    isNormalUser  = true;
    description   = "dev";
    extraGroups   = [ "networkmanager" "wheel" "docker"];

  };
  users.users."per" = {
    isNormalUser  = true;
    description   = "per";
    extraGroups   = [ "networkmanager" "wheel" ];
     
  };


  # ===========================================================================
  # HOME MANAGER
  # ===========================================================================

  home-manager.useGlobalPkgs   = true;
  home-manager.useUserPackages = true;

  # ── dev ─────────────────────────────────────────────────────────────────────
  home-manager.users.dev = { pkgs, ... }: {
    imports = [ /home/dev/.config/home-manager/home.nix ];
  };

  # ── per ─────────────────────────────────────────────────────────────────────
  home-manager.users.per = { pkgs, ... }: {
    imports = [ /home/per/.config/home-manager/home.nix ];
  };


  # ===========================================================================
  # STATE VERSION
  # ===========================================================================

  # This value determines the NixOS release from which the default settings
  # for stateful data (file locations, database versions, etc.) were taken.
  # It is perfectly fine and recommended to leave this at the release version
  # of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?
}
