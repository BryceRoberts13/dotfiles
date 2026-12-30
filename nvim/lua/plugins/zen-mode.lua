return {
  "folke/zen-mode.nvim",
  cmd = "ZenMode",
  keys = {
    { "<leader>mz", "<cmd>ZenMode<cr>", desc = "toggle zen / centered reading mode" },
  },
  opts = {
    -- Blank border styled with Normal bg (`ZenBorder`) acts as 1-cell inner padding on all 4 sides
    border = { " ", " ", " ", " ", " ", " ", " ", " " },
    window = {
      backdrop = 0.80,
      width = 76,
      height = 0.90,
      options = {
        signcolumn = "no",
        number = false,
        relativenumber = false,
        foldcolumn = "0",
        cursorline = true,
        cursorcolumn = false,
        colorcolumn = "",
        list = false,
      },
    },
    plugins = {
      options = {
        enabled = true,
        ruler = false,
        showcmd = false,
        laststatus = 0,
      },
      tmux = { enabled = false },
    },
    on_open = function(win)
      -- Add 2 cells of clean Normal-colored left padding inside the sheet (3 total with left border)
      vim.wo[win].statuscolumn = "%#Normal#  "
      vim.schedule(function()
        local ok_rm, rm = pcall(require, "render-markdown")
        if ok_rm and type(rm.render) == "function" then
          pcall(rm.render)
        end
        local ok_mm, minimap = pcall(require, "mini.map")
        local tab = vim.api.nvim_get_current_tabpage()
        if ok_mm and minimap.current and minimap.current.win_data and minimap.current.win_data[tab] then
          pcall(minimap.refresh)
        end
      end)
    end,
    on_close = function()
      vim.schedule(function()
        local ok_rm, rm = pcall(require, "render-markdown")
        if ok_rm and type(rm.render) == "function" then
          pcall(rm.render)
        end
        local ok_mm, minimap = pcall(require, "mini.map")
        local tab = vim.api.nvim_get_current_tabpage()
        if ok_mm and minimap.current and minimap.current.win_data and minimap.current.win_data[tab] then
          pcall(minimap.refresh)
        end
      end)
    end,
  },
}
