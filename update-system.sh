#!/usr/bin/env bash
# Copies the main nix config and hardware config to this folder

# Switch to the directory where this script is located
cd "$(dirname "$0")" || exit

echo "Copying system configs..."
cp /etc/nixos/configuration.nix ./configuration.nix
cp /etc/nixos/hardware-configuration.nix ./hardware-configuration.nix

echo "System configs updated successfully!"
