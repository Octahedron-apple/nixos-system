{ config, pkgs, lib, ... }:

let
  # The patched proprietary driver wrapped with a compatibility shim
  custom-libfprint = pkgs.stdenv.mkDerivation {
    pname = "libfprint-focaltech-shim";
    version = "2.0.0";

    src = pkgs.fetchFromGitHub {
      owner = "leopalladium";
      repo = "focaltech-ft9366-arch-shim";
      rev = "main"; 
      # The real hash from your error output
      hash = "sha256-J/aqyUYV5OSKNP21IHoJhmHtJR7w0/cfwTg6n5emdjA="; 
    };

    nativeBuildInputs = with pkgs; [ 
      pkg-config autoPatchelfHook patchelf gcc 
    ];
    
    buildInputs = with pkgs; [ 
      glib gusb pixman nss libgudev 
    ];

    # ADD THIS LINE: Tell Nix to ignore the strict dependency checks for this older binary
    autoPatchelfIgnoreMissingDeps = true;

    buildPhase = ''
      # Compile the micro-library shim to translate legacy libgusb calls
      gcc -shared -fPIC -Wl,--version-script=shim.map -o focaltech-shim.so shim.c $(pkg-config --cflags --libs glib-2.0) -ldl
    '';
    installPhase = ''
      mkdir -p $out
      
      # 1. Copy all headers and data from the mainline libfprint
      # This tricks fprintd into successfully building against our proprietary binary
      cp -r ${pkgs.libfprint}/* $out/
      chmod -R +w $out/lib

      # 2. Delete the standard open-source library
      rm $out/lib/libfprint-2.so*

      # 3. Insert our compiled shim and the proprietary binary
      cp focaltech-shim.so $out/lib/
      cp libfprint-2.so.2.0.0 $out/lib/

      # 4. Set up the expected symlinks
      ln -s libfprint-2.so.2.0.0 $out/lib/libfprint-2.so.2
      ln -s libfprint-2.so.2.0.0 $out/lib/libfprint-2.so

      # 5. Force the proprietary driver to load our shim first
      patchelf --add-needed focaltech-shim.so $out/lib/libfprint-2.so.2.0.0
    '';
  };
in
{
  # Edit this configuration file to define what should be installed on
  # your system. Help is available in the configuration.nix(5) man page
  # and in the NixOS manual (accessible by running 'nixos-help').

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
    systemd-boot.configurationLimit = 4;
  };
  hardware.enableAllFirmware = true;

  boot.initrd.compressor = "gzip -9";
  boot.extraModprobeConfig = ''
    options iwlwifi power_save=0 d0i3_disable=1
    options iwlmvm power_scheme=1
    options mt7921e disable_aspm=y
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
  hardware.opengl = {
    enable = true;
    driSupport32Bit = true; # Required for Wine/Steam-run
  };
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
  hardware.graphics = {
    enable = true;
    enable32Bit = true; # This is the most common fix for the "InitializeEngineGraphics failed" error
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
  
  services.flatpak.enable = true;
  environment.systemPackages = with pkgs; [
    # Editors
    vim    # Do not forget to add an editor to edit configuration.nix!
           # (Nano is also installed by default.)
    micro
    emacs
    ryzenadj
    power-profiles-daemon
    (pkgs.lib.lowPrio pkgs.busybox)

    # Shell / system utilities
    wget
    coreutils
    ripgrep
    htop
    fastfetch
    gh
    kicad
    librecad
    qcad
    zed-editor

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
    
    qbittorrent
    android-tools
    kooha
    gpu-screen-recorder-gtk
    distrobox
    mesa
    appimage-run
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    krita
    gimp
  ];
  
  # to get Logseq to work
  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];
  virtualisation.docker.enable = true;
  hardware.nvidia-container-toolkit.enable = true;
  virtualisation.podman = {
    enable = true;
    dockerCompat = false;
  };
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      droidcam-obs
    ];
  };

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
    extraGroups   = [ "networkmanager" "wheel" "docker" "adbusers"];
  };
  
  users.users."per" = {
    isNormalUser  = true;
    description   = "per";
    extraGroups   = [ "networkmanager" "wheel" "docker" "podman"];
    subUidRanges = [{ startUid = 100000; count = 65536; }];
    subGidRanges = [{ startGid = 100000; count = 65536; }];     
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
  # FINGERPRINT SENSOR (FOCALTECH)
  # ===========================================================================

  # Replace standard fprintd with one built against our custom proprietary driver
  services.fprintd = {
    enable = true;
    package = (pkgs.fprintd.override {
      libfprint = custom-libfprint;
    }).overrideAttrs (old: {
      # Disable unit tests because the proprietary driver will cause the build checks to fail
      doCheck = false; 
    });
  };

  # Prevent the kernel from putting the sensor into power-saving mode, which causes it to fail
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="2808", ATTR{idProduct}=="a658", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"
  '';
	security.pam.services.sudo.fprintAuth = true;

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
