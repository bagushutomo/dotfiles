{ ... };

{
	nix.enable = false;
	nixpkgs.config.allowUnfree = true;

	system.primaryUser = "ocean";
	system.stateVersion = 6;
}