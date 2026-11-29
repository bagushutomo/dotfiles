{
  description = "Bagushutomo dotfiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05";
  };

  outputs = { self, nixpkgs, ... }@inputs: {
    nixosConfigurations.my-hostname = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs; };
      modules = [./configuration.nix];
    };
  };
}