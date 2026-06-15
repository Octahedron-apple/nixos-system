{ config, pkgs, ... }: 
{ home.username = "dev";
 home.homeDirectory = "/home/dev";
  home.stateVersion = "26.05";
  nixpkgs.config.allowUnfree = true;
  home.packages = with pkgs;
    [ micro 
    kdePackages.kate  
    git 
    vscode 
    antigravity 
    gnome-extension-manager 
    picocrypt 
    floorp-bin
    opencode
    logseq
    ffmpeg
    brave];
  programs.git = { enable = true;
      settings = {
      	user = {
      name = "Bhavya Singh";
      email = "bhavya1singh1@gmail.com";
    	};
      };
      };
      
  programs.home-manager.enable = true; 
  
  nixpkgs.config = {
  permittedInsecurePackages = [
    "electron-39.8.10"
  ];
};
}
