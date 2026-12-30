return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    if vim.fn.executable("tree-sitter") == 0 then
      for _, brew_bin in ipairs({
        (vim.env.HOMEBREW_PREFIX or "/opt/homebrew") .. "/bin",
        "/usr/local/bin",
      }) do
        if vim.fn.executable(brew_bin .. "/tree-sitter") == 1 then
          vim.env.PATH = brew_bin .. ":" .. vim.env.PATH
          break
        end
      end
    end

    local install_dir = vim.fs.joinpath(vim.fn.stdpath("data") --[[@as string]], "site")
    require("nvim-treesitter").setup({
      install_dir = install_dir,
    })

    local langs = {
      "python",
      "cpp",
      "c",
      "c_sharp",
      "lua",
      "vim",
      "vimdoc",
      "javascript",
      "typescript",
      "html",
      "css",
      "markdown",
      "markdown_inline",
      "latex", -- $...$ / $$...$$ math blocks (injection target for render-markdown.nvim)
    }
    vim.defer_fn(function()
      require("nvim-treesitter").install(langs)
    end, 0)

    vim.api.nvim_create_autocmd("FileType", {
      callback = function(args)
        local ok = pcall(vim.treesitter.start, args.buf)
        if ok then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
