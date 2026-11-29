{ pkgs }:

pkgs.buildEnv {
	name = "ocean";

	paths = with pkgs; [
		git
	];
}