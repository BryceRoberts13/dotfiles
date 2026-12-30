return {
  "stevearc/conform.nvim",
  lazy = true,
  ft = { "markdown", "quarto" },
  config = function()
    require("conform").setup({
      formatters_by_ft = {
        markdown = { "mdformat" },
        quarto = { "mdformat" },
      },
      format_on_save = function(bufnr)
        if require("lib.vault_path").path_in_vault(vim.api.nvim_buf_get_name(bufnr)) then
          return nil
        end
        return { timeout_ms = 500, lsp_format = "fallback" }
      end,
    })
  end,
}
