# nix-darwin Setup Design

## Overview
A declarative macOS system configuration using `nix-darwin` via Nix flakes. This allows for a reproducible environment that can be version-controlled, starting with a minimal configuration and gradually migrating existing dotfiles, macOS preferences, and GUI applications over time.

## Architecture
- **Nix Installation**: Determinate Systems Nix Installer (enables Flakes by default).
- **Core Structure**: Flake-based system configuration stored in `~/.config/nix-darwin`.
- **Primary Source Files**:
  - `flake.nix`: The entry point defining inputs (like `nixpkgs` and `nix-darwin`) and outputs (the system configuration).
  - `configuration.nix`: The declarative specification of system packages, macOS defaults, and enabled services.

## Migration Strategy
1. **Phase 1 (The MVP)**: Install Nix, initialize the base flake, build the system with a minimal set of basic CLI tools (e.g., `git`, `ripgrep`), and verify the declarative environment works.
2. **Phase 2 (macOS Settings)**: Migrate core system settings such as Dock preferences, keyboard repeat rates, Finder configuration, etc.
3. **Phase 3 (GUI Apps)**: Leverage `nix-darwin`'s `homebrew` module to declaratively install and manage macOS GUI applications (Casks) and App Store apps (via `mas`).
4. **Phase 4 (Dotfiles Management)**: Introduce `home-manager` as a module within the `nix-darwin` flake to manage user-specific dotfiles (like shell configurations, editor settings) entirely inside the Nix ecosystem.

## Error Handling & Rollbacks
- Nix generation history allows for safe and immediate rollback to previous configurations if an update breaks the system (`darwin-rebuild switch --rollback`).
- The Determinate Systems installer provides a safe uninstallation script to completely remove Nix if needed.

## Testing & Validation
- Run `darwin-rebuild build --flake .` to ensure the configuration compiles successfully without syntax errors or broken derivations before applying it.
- Run `darwin-rebuild switch --flake .` to apply changes and verify that the specified packages are natively available in the shell environment.
