return {
  "bullets-vim/bullets.vim",
  ft = { "markdown", "text", "gitcommit", "quarto" },
  init = function()
    -- Two-state toggle: [ ] ↔ [X] (no partial states)
    vim.g.bullets_checkbox_markers = " X"
    -- Nested checkbox support: parent reflects child state
    vim.g.bullets_checkbox_partials_toggle = 1
    -- Nested outline: demote/promote cycles markers (e.g. 1. → a. → -)
    -- Default levels: ROM, ABC, num, abc, rom, std-, std*, std+
    -- Tab / S-Tab in insert, normal, and visual (defaults keep <C-t>/<C-d>, >>/<<)
    vim.g.bullets_custom_mappings = {
      { "imap", "<Tab>", "<Plug>(bullets-demote)" },
      { "imap", "<S-Tab>", "<Plug>(bullets-promote)" },
      { "nmap", "<Tab>", "<Plug>(bullets-demote)" },
      { "nmap", "<S-Tab>", "<Plug>(bullets-promote)" },
      { "vmap", "<Tab>", "<Plug>(bullets-demote)" },
      { "vmap", "<S-Tab>", "<Plug>(bullets-promote)" },
    }
  end,
}
