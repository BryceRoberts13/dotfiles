-- Bootstrap lazy.nvim (same as lazy.lua)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
end
vim.opt.rtp:prepend(lazypath)

-- IDE-safe plugins only. Excluded: lsp-zero, neotree, tmux-navigator
-- Use Cursor Harpoon (VS Code commands); init-w-IDE.lua wires the same <leader> keys.
local specs = {
  require("plugins.fugitive"),
  require("plugins.undotree"),
  require("plugins.flash"),
  require("plugins.telescope"),
  require("plugins.catppuccin"),
  require("plugins.lualine"),
  require("plugins.treesitter"),
}

-- Harpoon with remapped keys (avoids conflict with <C-h/j/k/l> pane nav)
local harpoon_spec = require("plugins.harpoon")
harpoon_spec.config = function()
  local harpoon = require("harpoon")
  harpoon:setup()
  vim.keymap.set("n", "<leader>a", function() harpoon:list():add() end)
  vim.keymap.set("n", "<leader>e", function() harpoon.ui:toggle_quick_menu(harpoon:list()) end, { desc = "harpoon menu" })
  -- Placeholder: use <leader>1-4 for harpoon slots (refine keymaps later)
  vim.keymap.set("n", "<leader>1", function() harpoon:list():select(1) end)
  vim.keymap.set("n", "<leader>2", function() harpoon:list():select(2) end)
  vim.keymap.set("n", "<leader>3", function() harpoon:list():select(3) end)
  vim.keymap.set("n", "<leader>4", function() harpoon:list():select(4) end)
  vim.keymap.set("n", "<C-S-P>", function() harpoon:list():prev() end)
  vim.keymap.set("n", "<C-S-N>", function() harpoon:list():next() end)
end
table.insert(specs, harpoon_spec)

require("lazy").setup(specs)
