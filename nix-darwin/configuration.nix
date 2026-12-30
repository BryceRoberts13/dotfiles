{ pkgs, ... }:

{
  # Required for system.defaults (Dock, keyboard, Finder) to apply to the right user
  system.primaryUser = "bryceroberts";

  environment.systemPackages = [
    pkgs.git
    pkgs.ripgrep
  ];

  # Auto upgrade nix package.
  nix.package = pkgs.nix;

  # Necessary for using flakes on this system.
  nix.settings.experimental-features = "nix-command flakes";

  # Set Git commit hash for darwin-version.
  system.configurationRevision = null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 5;

  # The platform the configuration will be used on.
  nixpkgs.hostPlatform = "aarch64-darwin"; 
}
