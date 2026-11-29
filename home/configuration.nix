{ ... };

{
	nix.enable = false;
	nixpkgs.config.allowUnfree = true;
	// nixpkgs.hostPlatform = "aarch64-darwin";

	system.primaryUser = "bagus";
	system.stateVersion = 6;
}