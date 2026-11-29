{
	description = "Bagushutomo dotfiles";

	inputs = {
		inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
	};

	outputs = { self, nixpkgs, ... }@inputs: {
		nixosConfigurations."ocean" = nixpkgs.lib.nixosSystem {
			system = "x86_64-linux";
			modules = [./configuration.nix];
		}
	};
}
