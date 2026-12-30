# Interactive Nushell settings. Loaded after env.nu.
# Reference: https://www.nushell.sh/book/configuration.html

$env.config = ($env.config | merge {
    show_banner: false
    table: ($env.config.table? | default {} | merge {
        mode: rounded
    })
    completions: ($env.config.completions? | default {} | merge {
        case_sensitive: false
        quick: true
        partial: true
        algorithm: fuzzy
    })
    history: ($env.config.history? | default {} | merge {
        max_size: 100_000
        sync_on_enter: true
    })
})
