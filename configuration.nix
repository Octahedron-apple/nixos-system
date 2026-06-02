# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      <home-manager/nixos>
    ];

  # Bootloader.
boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.enable = true;
boot.loader.systemd-boot.configurationLimit = 1;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;
  # Disable NetworkManager's Wi-Fi power saving
  networking.networkmanager.wifi.powersave = false;
  services.xserver.videoDrivers = [ "nvidia" ];
  
    # 3. Configure NVIDIA specific settings
    hardware.nvidia = {
      # Modesetting is required for most modern setups
      modesetting.enable = true;
  
      # Nvidia power management. Experimental, and can cause sleep/suspend issues.
      powerManagement.enable = false;
      # Fine-grained power management. Turns off GPU when not in use.
      powerManagement.finegrained = false;
  
      # Use the NVidia open source kernel module (not to be confused with nouveau)
      # Only available for Driver 515.43.04+ and Turing architecture or newer (GTX 16xx, RTX 20xx+)
      open = false;
  
      # Enable the Nvidia settings menu (accessible via `nvidia-settings`)
      nvidiaSettings = true;
  
      # Select the appropriate driver version for your specific GPU
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
   services.ollama = {
  enable = true;
  package = pkgs.ollama-cuda;
};    # If you use TLP for battery management, force radios to stay on
    boot.initrd.compressor = "gzip -9";
services.tlp = {
    enable = true;
    settings = {
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "off";
      USB_AUTOSUSPEND = 0; 
    };
  };

  # Explicitly disable PPD to resolve the conflict with TLP
  services.power-profiles-daemon.enable = false;
  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.xserver.displayManager.gdm.enable = true;
  services.xserver.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;
  system.copySystemConfiguration = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."dev" = {
    isNormalUser = true;
    description = "dev";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
    #  thunderbird
      micro
      kdePackages.kate # Fixed: Kate is bundled under KDE packages
      vscodium
      git
      vscode
      antigravity
      gnome-extension-manager
      picocrypt
    ];
  };
  users.users."per" = {
    isNormalUser = true;
    description = "per";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
    #  thunderbird
      krita
      floorp-bin
      micro
      kdePackages.kate # Fixed: Kate is bundled under KDE packages
      vscodium
      git
      gnome-extension-manager
      picocrypt
    ];
  };
  services.logind = {
      lidSwitch = "lock";
      
      # Optional: Apply the same behavior when plugged into power
      lidSwitchExternalPower = "lock";
      
      # Optional: Apply the same behavior when an external monitor is connected
      lidSwitchDocked = "lock";
    };

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
   vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
   wget
   micro
   gnome-tweaks
   nvtopPackages.nvidia
   htop
   fastfetch
   
  ];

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

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;

  # ---------------------------------------
  # Home Manager configuration for 'dev'
  # ---------------------------------------
  home-manager.users.dev = { pkgs, ... }: {
    home.stateVersion = "26.05";
    
    programs.git = {
      enable = true;
      userName  = "Bhavya Singh";
      userEmail = "bhavya1singh1@gmail.com";
    };
  };

  # ---------------------------------------
  # Home Manager configuration for 'per'
  # ---------------------------------------
  home-manager.users.per = { pkgs, ... }: {
    home.stateVersion = "26.05";
    
  };
}
