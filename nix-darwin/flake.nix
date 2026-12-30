{
  description = "Minimal nix-darwin system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    darwin.url = "github:LnL7/nix-darwin";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, darwin, nixpkgs }: {
    darwinConfigurations."simple" = darwin.lib.darwinSystem {
      system = "aarch64-darwin"; # Assuming Apple Silicon
      modules = [ ./configuration.nix ./macos-defaults.nix ];
    };
  };
}
