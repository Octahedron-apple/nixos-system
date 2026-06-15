#!/usr/bin/env bash
# Copies the per home manager config to this folder

# Switch to the directory where this script is located
cd "$(dirname "$0")" || exit

echo "Copying per home-manager config..."
cp /home/per/.config/home-manager/home.nix ./per-hm/home.nix

echo "Per home-manager config updated successfully!"
