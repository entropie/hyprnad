{
  description = "hyprnad is hyprland configured my xmonad used to be";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # hyprland = {
    #   # url = "github:hyprwm/Hyprland/v0.56.2";
    #   # url = "github:hyprwm/Hyprland";
    #   url = "github:hyprwm/Hyprland/d50ca8950ac8753c54e50b6d44f4461df14bfabb";
    #   # inputs.nixpkgs.follows = "nixpkgs";
    # };

    hyprland = {
      url = "github:hyprwm/Hyprland/v0.57.0";
      inputs.nixpkgs.url =
        "github:NixOS/nixpkgs/09063bd1f2b36fd9fd793c36dfade7bd40a93dfc";
    };
   

    pyprland = {
      url = "github:hyprland-community/pyprland/3.4.3";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprgamma-src = {
      #url = "github:surprizeattackxx-dotcom/hypr-gamma";
      url = "github:entropie/hypr-gamma";
      flake = false;
    };

    hyprgrass = {
      # Upstream compatibility pin for Hyprland v0.57.0.
      url = "github:horriblename/hyprgrass/8ca1af717d5b4ea1215a781df52bcef02d7b15e6";
      inputs.hyprland.follows = "hyprland";
    };

  };

  outputs = inputs@{ self, ... }: {
    nixosModules = rec {
      default = import ./modules/hyprland {
        inherit inputs;
      };

      hyprland = default;
    };
  };
}
