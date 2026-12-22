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
      hash = "sha256-J/aqyUYV5OSKNP21IHoJhmHtJR7w0/cfwTg6n5emdjA=";
    };

    nativeBuildInputs = with pkgs; [
      pkg-config autoPatchelfHook patchelf gcc
    ];

    buildInputs = with pkgs; [
      glib gusb pixman nss libgudev
    ];

    autoPatchelfIgnoreMissingDeps = true;

    buildPhase = ''
      gcc -shared -fPIC -Wl,--version-script=shim.map -o focaltech-shim.so shim.c $(pkg-config --cflags --libs glib-2.0) -ldl
    '';
    installPhase = ''
      mkdir -p $out

      cp -r ${pkgs.libfprint}/* $out/
      chmod -R +w $out/lib

      rm $out/lib/libfprint-2.so*

      cp focaltech-shim.so $out/lib/
      cp libfprint-2.so.2.0.0 $out/lib/

      ln -s libfprint-2.so.2.0.0 $out/lib/libfprint-2.so.2
      ln -s libfprint-2.so.2.0.0 $out/lib/libfprint-2.so

      patchelf --add-needed focaltech-shim.so $out/lib/libfprint-2.so.2.0.0
    '';
  };
in
{
  # ===========================================================================
  # IMPORTS
  # ===========================================================================

  imports = [
    ./hardware-configuration.nix
    ./gpu.nix
    ./dev.nix
    ./packages.nix
  ];

  # ===========================================================================
  # BOOT
  # ===========================================================================

  boot.loader = {
    efi.canTouchEfiVariables        = true;
    systemd-boot.enable             = true;
    systemd-boot.configurationLimit = 4;
  };
  hardware.enableAllFirmware = true;

  boot.initrd.compressor = "gzip -9";
  boot.extraModprobeConfig = ''
    options snd_hda_intel power_save=0 power_save_controller=N
    options iwlwifi power_save=0 d0i3_disable=1
    options iwlmvm power_scheme=1
    options mt7921e disable_aspm=y
  '';
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ===========================================================================
  # NETWORKING
  # ===========================================================================

  networking.hostName = "nixos";

  networking.networkmanager = {
    enable = true;
    wifi.powersave = false;
  };

  # ===========================================================================
  # POWER MANAGEMENT
  # ===========================================================================

  services.power-profiles-daemon.enable = true;

  services.tlp = {
    enable = false;
    settings = {
      WIFI_PWR_ON_AC  = "off";
      WIFI_PWR_ON_BAT = "off";
      USB_AUTOSUSPEND = 0;
    };
  };

  services.logind = {
    lidSwitch              = "lock";
    lidSwitchExternalPower = "lock";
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

  services.xserver = {
    enable = true;
    displayManager.gdm.enable   = true;
    desktopManager.gnome.enable = true;
    xkb = {
      layout  = "us";
      variant = "";
    };
  };

  # ===========================================================================
  # AUDIO (PipeWire)
  # ===========================================================================

  services.pulseaudio.enable = false;
  security.rtkit.enable      = true;

  services.pipewire = {
    enable            = true;
    alsa.enable       = true;
    alsa.support32Bit = true;
    pulse.enable      = true;
  };

  # ===========================================================================
  # PRINTING
  # ===========================================================================

  services.printing.enable = true;

  # ===========================================================================
  # NIX SETTINGS
  # ===========================================================================

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  nixpkgs.config.allowUnfree = true;

  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];

  system.copySystemConfiguration = true;

  # ===========================================================================
  # USERS
  # ===========================================================================

  users.users."per" = {
    isNormalUser = true;
    description  = "per";
    extraGroups  = [ "networkmanager" "wheel" "docker" "podman" "adbusers" "video" "render" "input" ];
    subUidRanges = [{ startUid = 100000; count = 65536; }];
    subGidRanges = [{ startGid = 100000; count = 65536; }];
  };

  # ===========================================================================
  # FINGERPRINT SENSOR (FOCALTECH)
  # ===========================================================================

  services.fprintd = {
    enable = true;
    package = (pkgs.fprintd.override {
      libfprint = custom-libfprint;
    }).overrideAttrs (old: {
      doCheck = false;
    });
  };

  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="2808", ATTR{idProduct}=="a658", ATTR{power/control}="on", ATTR{power/autosuspend}="-1"
  '';
  security.pam.services.sudo.fprintAuth = true;

  # ===========================================================================
  # STATE VERSION
  # ===========================================================================

  system.stateVersion = "26.05";
}
