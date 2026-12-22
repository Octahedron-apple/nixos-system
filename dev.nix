{ config, pkgs, lib, ... }:

let
  antigravityPkgs = (builtins.getFlake "git+https://github.com/jacopone/antigravity-nix").overlays.default pkgs pkgs;

  # Launches the target IDE as the isolated `devbox` user (HOME=/home/per/DEV/DEV/.sandbox_home),
  # forwarding the current Wayland/X11/PipeWire session sockets via ACLs without outer bwrap nesting.
  mkUserSandboxedApp = { name, pkg }:
    let
      wrapper = pkgs.writeShellApplication {
        inherit name;
        runtimeInputs = [ pkgs.coreutils pkgs.util-linux pkgs.acl pkgs.xhost ];
        text = ''
          SANDBOX_USER="devbox"
          SANDBOX_UID="$(id -u "$SANDBOX_USER")"
          SANDBOX_RUNTIME="/run/user/$SANDBOX_UID"
          HOST_RUNTIME="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
          SANDBOX_HOME="/home/per/DEV/DEV/.sandbox_home"
          TARGET_CWD="$(pwd)"

          # Allow devbox to connect to X11 if XWayland/X11 is active
          if [ -n "''${DISPLAY:-}" ]; then
            xhost +SI:localuser:"$SANDBOX_USER" >/dev/null 2>&1 || true
          fi

          # Grant traverse/rw ACLs on host runtime sockets without chowning shared inodes
          if [ -d "$HOST_RUNTIME" ]; then
            setfacl -m "u:''${SANDBOX_USER}:x" "$HOST_RUNTIME" 2>/dev/null || true
          fi

          # Prepare devbox runtime dir & bind active Wayland / PipeWire sockets so GUI + audio work
          sudo -n /run/current-system/sw/bin/install -d -m 700 -o "$SANDBOX_USER" -g dev "$SANDBOX_RUNTIME"

          if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$HOST_RUNTIME/$WAYLAND_DISPLAY" ]; then
            setfacl -m "u:''${SANDBOX_USER}:rw" "$HOST_RUNTIME/$WAYLAND_DISPLAY" 2>/dev/null || true
            sudo -n /run/current-system/sw/bin/touch "$SANDBOX_RUNTIME/$WAYLAND_DISPLAY"
            if ! mountpoint -q "$SANDBOX_RUNTIME/$WAYLAND_DISPLAY"; then
              sudo -n /run/current-system/sw/bin/mount --bind "$HOST_RUNTIME/$WAYLAND_DISPLAY" "$SANDBOX_RUNTIME/$WAYLAND_DISPLAY"
            fi
          fi

          if [ -S "$HOST_RUNTIME/pipewire-0" ]; then
            setfacl -m "u:''${SANDBOX_USER}:rw" "$HOST_RUNTIME/pipewire-0" 2>/dev/null || true
            sudo -n /run/current-system/sw/bin/touch "$SANDBOX_RUNTIME/pipewire-0"
            if ! mountpoint -q "$SANDBOX_RUNTIME/pipewire-0"; then
              sudo -n /run/current-system/sw/bin/mount --bind "$HOST_RUNTIME/pipewire-0" "$SANDBOX_RUNTIME/pipewire-0"
            fi
          fi

          # Fall back to /home/per/DEV/DEV if launched from inside private /home/per
          if [[ "$TARGET_CWD" != /home/per/DEV/DEV* ]]; then
            TARGET_CWD="/home/per/DEV/DEV"
          fi

          exec sudo -n -u "$SANDBOX_USER" -H \
            /run/current-system/sw/bin/bash -c '
              export HOME="$1"
              export USER="$2"
              export LOGNAME="$2"
              export XDG_RUNTIME_DIR="$3"
              export WAYLAND_DISPLAY="$4"
              export DISPLAY="$5"
              export XAUTHORITY="$6"
              export NIXOS_OZONE_WL="$7"
              export PATH="/run/wrappers/bin:/run/current-system/sw/bin"
              cd "$8"
              shift 8
              exec "$@"
            ' _ \
              "$SANDBOX_HOME" \
              "$SANDBOX_USER" \
              "$SANDBOX_RUNTIME" \
              "''${WAYLAND_DISPLAY:-}" \
              "''${DISPLAY:-}" \
              "''${XAUTHORITY:-}" \
              "''${NIXOS_OZONE_WL:-1}" \
              "$TARGET_CWD" \
              "${pkg}/bin/${name}" "$@"
        '';
      };
    in
    pkgs.runCommand "${name}-devbox" { } ''
      mkdir -p $out/bin
      ln -s ${wrapper}/bin/${name} $out/bin/${name}

      if [ -d "${pkg}/share" ]; then
        cp -r ${pkg}/share $out/share
        chmod -R u+w $out/share
        if [ -d "$out/share/applications" ]; then
          for f in $out/share/applications/*.desktop; do
            substituteInPlace "$f" \
              --replace-quiet "${pkg}/bin/${name}" "/run/current-system/sw/bin/${name}"
          done
        fi
      fi
    '';

  wrappedApps =
    [
      (mkUserSandboxedApp {
        name = "zeditor";
        pkg = pkgs.zed-editor;
      })
    ]
    ++ (lib.optional (antigravityPkgs ? google-antigravity) (mkUserSandboxedApp {
      name = "antigravity";
      pkg = antigravityPkgs.google-antigravity;
    }))
    ++ (lib.optional (antigravityPkgs ? google-antigravity-ide) (mkUserSandboxedApp {
      name = "antigravity-ide";
      pkg = antigravityPkgs.google-antigravity-ide;
    }));
in
{
  # ===========================================================================
  # DEDICATED SANDBOX USER & SHARED PROJECT GROUP
  # ===========================================================================

  users.groups.dev = { };

  users.users.per.extraGroups = [ "dev" ];

  users.users.devbox = {
    isNormalUser = true;
    description  = "Isolated Development & AI Agent User";
    group        = "dev";
    home         = "/home/per/DEV/DEV/.sandbox_home";
    createHome   = true;
    shell        = pkgs.bash;
    extraGroups  = [ "docker" "video" "render" ];
  };

  # Ensure traversal, shared project directory, and sandbox home stay intact after rebuilds
  systemd.tmpfiles.rules = [
    "z /home/per 0710 per dev -"
    "d /home/per/DEV 0750 per dev -"
    "d /home/per/DEV/DEV 2775 per dev -"
    "d /home/per/DEV/DEV/.sandbox_home 0750 devbox dev -"
  ];

  # Allow `per` to mount runtime sockets as root and launch IDEs as `devbox` passwordlessly
  security.sudo.extraRules = [
    {
      users = [ "per" ];
      runAs = "devbox";
      commands = [
        {
          command = "/run/current-system/sw/bin/bash";
          options = [ "NOPASSWD" "SETENV" ];
        }
      ];
    }
    {
      users = [ "per" ];
      runAs = "root";
      commands = [
        {
          command = "/run/current-system/sw/bin/install";
          options = [ "NOPASSWD" ];
        }
        {
          command = "/run/current-system/sw/bin/touch";
          options = [ "NOPASSWD" ];
        }
        {
          command = "/run/current-system/sw/bin/mount";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # ===========================================================================
  # CONTAINERS & COMPATIBILITY LAYERS
  # ===========================================================================

  virtualisation.docker.enable = true;

  virtualisation.podman = {
    enable       = true;
    dockerCompat = false;
  };

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      stdenv.cc.cc.lib
      zlib
      zstd
      glib
      util-linux
    ];
  };

  services.envfs.enable = true;

  # ===========================================================================
  # GIT & DEV CONFIGURATION
  # ===========================================================================

  programs.git = {
    enable = true;
    config = {
      init.defaultBranch = "main";
    };
  };

  # ===========================================================================
  # DEV PACKAGES & SANDBOXED IDES
  # ===========================================================================

  environment.systemPackages = (with pkgs; [
    acl
    bubblewrap

    # Docker-backed Ollama CLI wrapper
    (writeShellScriptBin "ollama" ''
      if [ -t 0 ] && [ -t 1 ]; then
        exec docker exec -it ollama ollama "$@"
      else
        exec docker exec -i ollama ollama "$@"
      fi
    '')

    # Editors
    vim
    micro
    emacs
    vscodium

    # Runtimes & Compilers
    python3
    jdk
    gcc
    gnumake
    binutils
    pkg-config

    # Dev & Container Tooling
    gh
    wl-clipboard
    ltrace
    android-tools
    distrobox
    appimage-run
  ]) ++ wrappedApps;
}
