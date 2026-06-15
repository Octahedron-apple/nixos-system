#!/usr/bin/env bash
# Copies the dev home manager config to this folder

# Switch to the directory where this script is located
cd "$(dirname "$0")" || exit

echo "Copying dev home-manager config..."
cp /home/dev/.config/home-manager/home.nix ./dev-hm/home.nix

echo "Dev home-manager config updated successfully!"
