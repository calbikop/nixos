{
  description = "NixOS biko-msi";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    ryoku = {
      url = "github:aethctl/Ryoku-on-NixOS/main";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    serein = {
      url = "github:ViceVerse-cz/Serein";
    };
  };

  outputs = { self, nixpkgs, ryoku, lanzaboote, serein, ... }:
    {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { flakeIn = { inherit ryoku lanzaboote serein; }; };
        modules = [ ./configuration.nix ];
      };
    };
}
