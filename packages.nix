{ config, pkgs, lib, ... }:

{
  # ===========================================================================
  # DOCUMENTATION & FLATPAK
  # ===========================================================================

  documentation = {
    enable = true;
    man = {
      enable         = true;
      generateCaches = true;
    };
    dev.enable = true;
  };

  services.flatpak.enable = true;

  # ===========================================================================
  # PROGRAMS & MEDIA
  # ===========================================================================

  programs.firefox.enable = true;

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      droidcam-obs
    ];
  };

  # ===========================================================================
  # FONTS
  # ===========================================================================

  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      liberation_ttf
      nerd-fonts.jetbrains-mono
    ];

    fontconfig = {
      defaultFonts = {
        serif     = [ "Liberation Serif" "Noto Serif" ];
        sansSerif = [ "Noto Sans" "Liberation Sans" ];
        monospace = [ "JetBrainsMono Nerd Font" ];
        emoji     = [ "Noto Color Emoji" ];
      };
    };
  };

  # ===========================================================================
  # SHELL ALIASES
  # ===========================================================================

  environment.shellAliases = {
    # ── NixOS Management ────────────────────────────────────────────────────
    nix-switch  = "sudo nixos-rebuild switch";
    nix-boot    = "sudo nixos-rebuild boot";
    nix-test    = "sudo nixos-rebuild test";
    nix-edit    = "sudo gnome-text-editor /etc/nixos/configuration.nix";
    nix-update  = "sudo nix-channel --update && sudo nixos-rebuild switch";
    sysgit      = "sudo git -C /etc/nixos";
    nix-clean   = "sudo nix-env --delete-generations old && sudo nix-store --gc && sudo nix-store --optimize";

    # ── Python & Java Dev ────────────────────────────────────────────────────
    py       = "python3";
    pypack   = "pip list";
    pyserv   = "python3 -m http.server 8080";
    jcompile = "javac";
    jrun     = "java";

    # ── Build Essentials & Compiling ─────────────────────────────────────────
    gbuild = "gcc -Wall -Wextra -O2";
    m      = "make";

    # ── Quality of Life ───────────────────────────────────────────────────────
    ".."   = "cd ..";
    "..."  = "cd ../..";
    ll     = "ls -lha --color=auto";
    grep   = "grep --color=auto";
    comfy  = "nix run github:utensils/comfyui-nix";
  };

  # ===========================================================================
  # SYSTEM PACKAGES
  # ===========================================================================

  environment.systemPackages = with pkgs; [
    # Browsers
    librewolf
    tor-browser
    chromium

    # Hardware / Power Utility
    ryzenadj

    # Shell / System Utilities
    wget
    coreutils
    ripgrep
    htop
    fastfetch
    hyfetch
    tree
    coreutils-full
    gnused
    patch
    gawk
    less
    (pkgs.lib.setPrio 150 pkgs.toybox)
    (pkgs.lib.setPrio 100 pkgs.busybox)

    # Emulator
    xemu
    extract-xiso

    # GNOME Extras
    gnome-tweaks

    # Office Suite
    libreoffice-fresh

    # Spell Checking Dependencies
    hunspell
    hunspellDicts.en_US-large

    # Media, Graphics & Downloads
    qbittorrent
    kooha
    gpu-screen-recorder-gtk
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    krita
    gimp

    # Man Pages
    man-pages
    man-pages-posix
    stdman

    # GNOME Extensions
    gnomeExtensions.burn-my-windows
    gnomeExtensions.clipboard-history
    gnomeExtensions.extension-list
    gnomeExtensions.focus-under-cursor-on-overview-exit
    gnomeExtensions.hide-top-bar
    gnomeExtensions.paperwm
    gnomeExtensions.quake-terminal
    gnomeExtensions.vertical-workspaces
    gnomeExtensions.workspace-matrix
    gnomeExtensions.blur-my-shell
    gnomeExtensions.rounded-window-corners-reborn
  ];
}
