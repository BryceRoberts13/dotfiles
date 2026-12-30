{ ... }:

{
  # Dock
  system.defaults.dock.autohide = true;
  system.defaults.dock.show-recents = false;
  system.defaults.dock.mru-spaces = false;
  system.defaults.dock.launchanim = false;
  system.defaults.dock.tilesize = 68;
  system.defaults.dock.show-process-indicators = true;
  system.defaults.dock.wvous-br-corner = 14; # Quick Note

  # Keyboard
  system.defaults.NSGlobalDomain.AppleKeyboardUIMode = 2; # Tab to focus (Sonoma+)
  system.defaults.NSGlobalDomain.InitialKeyRepeat = 15;
  system.defaults.NSGlobalDomain.KeyRepeat = 2;

  # Appearance
  system.defaults.NSGlobalDomain.AppleInterfaceStyle = "Dark";

  # Trackpad
  system.defaults.NSGlobalDomain."com.apple.trackpad.scaling" = 2.5;
  system.defaults.NSGlobalDomain."com.apple.trackpad.forceClick" = true;

  # Finder
  system.defaults.finder.AppleShowAllFiles = true;
  system.defaults.finder._FXShowPosixPathInTitle = true;
  system.defaults.finder.FXPreferredViewStyle = "clmv"; # Column view
  system.defaults.finder.ShowStatusBar = false;
}
