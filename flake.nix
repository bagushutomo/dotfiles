{
	description = "Bagushutomo dotfiles";

	inputs = {
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
	};

	outputs = { self, nixpkgs, ... }@inputs: {
		packages.x86_64-linux.default = import ./configuration.nix {
			pkgs = nixpkgs.legacyPackages.x86_64-linux;
		};
	};
}
