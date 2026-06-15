{ config, pkgs, ... }: { home.username = "per"; 
home.homeDirectory = "/home/per"; 
home.stateVersion = "26.05"; 
home.packages = with pkgs; 
[ krita 
floorp-bin 
micro 
kdePackages.kate 
vscodium 
git 
gnome-extension-manager 
picocrypt 
upscayl 
helix
converseen
inkscape
imagemagick
potrace
vtracer
blender
hyfetch
brave
]; 
programs.home-manager.enable = true; }
