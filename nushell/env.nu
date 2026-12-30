# Environment for Nushell (loaded before config.nu).
#
# Dotfiles in ~/.config/nushell: set XDG_CONFIG_HOME to ~/.config before starting nu
# (e.g. in your terminal app or login shell), so $nu.default-config-dir is this folder.
# Otherwise macOS uses ~/Library/Application Support/nushell — symlink that to here if you prefer.

const brew_bins = [/opt/homebrew/bin /usr/local/bin]

for bin in $brew_bins {
    if ($bin | path exists) and ($bin not-in $env.PATH) {
        $env.PATH = ($env.PATH | prepend $bin)
    }
}

let local_bin = ($nu.home-dir | path join ".local" "bin")
if ($local_bin | path exists) and ($local_bin not-in $env.PATH) {
    $env.PATH = ($env.PATH | prepend $local_bin)
}
