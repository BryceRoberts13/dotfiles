return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = { "markdown", "quarto" },
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  config = function()
    -- render-markdown runs `utftex` / `latex2text` from PATH; GUI Neovim often omits Homebrew.
    for _, brew_bin in ipairs({
      (vim.env.HOMEBREW_PREFIX or "/opt/homebrew") .. "/bin",
      "/usr/local/bin",
    }) do
      if vim.fn.executable(brew_bin .. "/utftex") == 1 or vim.fn.executable(brew_bin .. "/latex2text") == 1 then
        vim.env.PATH = brew_bin .. ":" .. vim.env.PATH
        break
      end
    end

    require("render-markdown").setup({
      file_types = { "markdown", "quarto" },
      sign = { enabled = false },
      heading = {
        -- Descending bar markers avoid double-numbering on headings like "## 1. Title"
        icons = { "▌ ", "▍ ", "▎ ", "▏ ", "· ", "· " },
        border = true,
        border_virtual = true,
        left_pad = 1,
        right_pad = 1,
      },
      bullet = {
        icons = { "•", "◦", "▪", "▫" },
      },
      checkbox = {
        enabled = true,
        right_pad = 0,
        unchecked = {
          icon = "󰄱 ",
          highlight = "RenderMarkdownUnchecked",
        },
        checked = {
          icon = "󰱒 ",
          highlight = "RenderMarkdownChecked",
          scope_highlight = "@markup.strikethrough",
        },
        custom = {
          todo = {
            raw = "[-]",
            rendered = "󰥔 ",
            highlight = "RenderMarkdownTodo",
          },
        },
      },
      code = {
        border = "thin",
        width = "block",
        min_width = 60,
        left_pad = 2,
        right_pad = 2,
      },
      quote = {
        icon = "▎",
        repeat_linebreak = true,
      },
      dash = {
        icon = "─",
      },
      pipe_table = {
        preset = "round",
      },
      latex = {
        enabled = true,
        render_modes = false,
        converter = { "utftex", "latex2text" },
        highlight = "RenderMarkdownMath",
        position = "center",
        top_pad = 0,
        bottom_pad = 0,
      },
    })
  end,
}
