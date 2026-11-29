{ ... };

{
	nix.enable = false;
	nixpkgs.config.allowUnfree = true;
	nixpkgs.hostPlatform = "x86_64-linux";

	system.primaryUser = "bagus";
	system.stateVersion = 6;
}