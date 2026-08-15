{ config, pkgs, ... }: 
{ home.username = "dev";
 home.homeDirectory = "/home/dev";
  home.stateVersion = "26.05";
  nixpkgs.config.allowUnfree = true;
  home.packages = with pkgs;
    [ micro 
    kdePackages.kate  
    git 
(builtins.getFlake "github:jacopone/antigravity-nix").packages.${pkgs.system}.google-antigravity-ide
    gnome-extension-manager 
    picocrypt 
    floorp-bin
    opencode
    logseq
    ffmpeg
    brave
    helix
    lapce

    rio 
    
    
    vscodium
    
    
    # Web Development
  vscode-langservers-extracted  # Gives you BOTH html-language-server and css-language-server
  typescript-language-server    # Language server for JS and TS

  # Systems & Backend
  pyright                       # Python
  clang-tools                   # C and C++ (provides the 'clangd' binary)
  jdt-language-server  
  krita
  # Java
  ];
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
programs.bash = {
  enable = true;
  initExtra = ''
    # Define the exact path to your external init file
    EXTERNAL_BASH_INIT="$HOME/.Bash/init.sh"

    # Error handling: check if the file exists (-f) and is readable (-r)
    if [ -f "$EXTERNAL_BASH_INIT" ] && [ -r "$EXTERNAL_BASH_INIT" ]; then
      source "$EXTERNAL_BASH_INIT"
    else
      # Graceful fallback: alerts you without crashing the shell session
      echo "Notice: External bash init not found or unreadable at: $EXTERNAL_BASH_INIT"
    fi
  '';
};
}
