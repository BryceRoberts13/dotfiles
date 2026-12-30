# nix-darwin Setup Implementation Plan

> **For agent:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Create a minimal, working `nix-darwin` flake configuration and apply it to the system.

**Architecture:** A Flake-based nix-darwin setup stored in `~/.config/nix-darwin` using the Determinate Systems Nix installer.

**Tech Stack:** Nix, nix-darwin, macOS

---

### Task 1: Install Nix via Determinate Systems

**Files:**
- Modify: System state (Nix installation)

**Step 1: Write the failing test**
Run: `nix --version`
Expected: FAIL, command not found (or fails if not installed)

**Step 2: Run test to verify it fails**
Run: `nix --version`
Expected: FAIL

**Step 3: Write minimal implementation**
Run the Determinate Systems installer.
```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install --no-confirm
```

**Step 4: Run test to verify it passes**
Run: `nix --version`
Expected: PASS with version output. Note: May require opening a new shell or sourcing `/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh`.

**Step 5: Commit**
(No repository change, just system state).

---

### Task 2: Create Core Configuration Files

**Files:**
- Create: `/Users/bryceroberts/.config/nix-darwin/flake.nix`
- Create: `/Users/bryceroberts/.config/nix-darwin/configuration.nix`

**Step 1: Write the failing test**
Run: `nix build .#darwinConfigurations.simple.system` in `~/.config/nix-darwin`
Expected: FAIL (no flake.nix exists)

**Step 2: Run test to verify it fails**
Run: `nix build .#darwinConfigurations.simple.system`
Expected: FAIL

**Step 3: Write minimal implementation**

Create `/Users/bryceroberts/.config/nix-darwin/flake.nix`:
```nix
{
  description = "Minimal nix-darwin system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    darwin.url = "github:LnL7/nix-darwin";
    darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, darwin, nixpkgs }: {
    darwinConfigurations."simple" = darwin.lib.darwinSystem {
      system = "aarch64-darwin"; # Assuming Apple Silicon. Change to x86_64-darwin for Intel.
      modules = [ ./configuration.nix ];
    };
  };
}
```

Create `/Users/bryceroberts/.config/nix-darwin/configuration.nix`:
```nix
{ pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.git
    pkgs.ripgrep
  ];

  # Auto upgrade nix package and the daemon service.
  services.nix-daemon.enable = true;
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
```

**Step 4: Run test to verify it passes**
Run: `git add flake.nix configuration.nix && nix build .#darwinConfigurations.simple.system`
Expected: PASS (builds the system derivation without errors)

**Step 5: Commit**
```bash
git commit -m "feat: add base flake.nix and configuration.nix"
```

---

### Task 3: Apply the Configuration

**Files:**
- Modify: System state (activation of nix-darwin)

**Step 1: Write the failing test**
Run: `darwin-rebuild --help`
Expected: FAIL (command not found)

**Step 2: Run test to verify it fails**
Run: `darwin-rebuild --help`
Expected: FAIL

**Step 3: Write minimal implementation**
Run: 
```bash
nix run nix-darwin -- switch --flake .#simple
```

**Step 4: Run test to verify it passes**
Run: `darwin-rebuild --help`
Expected: PASS, prints help menu.

**Step 5: Commit**
(No repository change, system state is updated).
