-- Minimal init for VSCode-based IDEs (Cursor, Antigravity, etc.)
-- Goal: keep Cursor responsible for UI/LSP; use Neovim for motions + edits + keymaps.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Clipboard + notifications via VSCode when available
local ok_vscode, vscode = pcall(require, "vscode")
-- remaps.lua and lazy-ide skip keys that vscode-neovim handles when this is true
vim.g._in_vscode_ide = ok_vscode or false
if ok_vscode then
  vim.g.clipboard = vim.g.vscode_clipboard
  vim.notify = vscode.notify
end

-- Reuse your existing "safe" options + mappings; load IDE-safe plugins via lazy-ide.
pcall(require, "config_1.set")
pcall(require, "config_1.remaps")
pcall(require, "config_1.lazy-ide")

-- In Cursor, prefer VSCode-native explorer and pane navigation.
local function register_vscode_keymaps()
  if not ok_vscode then
    return
  end
  -- Harpoon: Cursor Harpoon uses "cursor-harpoon.*"; VSCode Harpoon (tobias-z) uses "vscode-harpoon.*". This is the only difference.
  local harpoon = "cursor-harpoon"

  -- call() is synchronous; chained action() calls were racing. Defer focus so the view is open first.
  vim.keymap.set("n", "<leader>pv", function()
    pcall(vscode.call, "workbench.view.explorer")
    vim.schedule(function()
      pcall(vscode.call, "workbench.files.action.focusFilesExplorer")
    end)
  end, { desc = "explorer" })

  vim.keymap.set("n", "<leader>zig", function()
    vscode.action("vscode-neovim.restart")
  end, { desc = "restart vscode-neovim" })

  vim.keymap.set("n", "<leader>a", function() vscode.action(harpoon .. ".addEditor") end, { desc = "harpoon add" })
  vim.keymap.set("n", "<leader>e", function() vscode.action(harpoon .. ".editorQuickPick") end, { desc = "harpoon menu" })
  vim.keymap.set("n", "<leader>1", function() vscode.action(harpoon .. ".gotoEditor1") end, { desc = "harpoon 1" })
  vim.keymap.set("n", "<leader>2", function() vscode.action(harpoon .. ".gotoEditor2") end, { desc = "harpoon 2" })
  vim.keymap.set("n", "<leader>3", function() vscode.action(harpoon .. ".gotoEditor3") end, { desc = "harpoon 3" })
  vim.keymap.set("n", "<leader>4", function() vscode.action(harpoon .. ".gotoEditor4") end, { desc = "harpoon 4" })
  vim.keymap.set("n", "<C-S-P>", function() vscode.action(harpoon .. ".gotoPreviousHarpoonEditor") end, { desc = "harpoon prev" })

  vim.keymap.set("n", "<C-h>", function()
    vscode.action("workbench.action.navigateLeft")
  end, { desc = "pane left" })
  vim.keymap.set("n", "<C-l>", function()
    vscode.action("workbench.action.navigateRight")
  end, { desc = "pane right" })
  vim.keymap.set("n", "<C-j>", function()
    vscode.action("workbench.action.navigateDown")
  end, { desc = "pane down" })
  vim.keymap.set("n", "<C-k>", function()
    vscode.action("workbench.action.navigateUp")
  end, { desc = "pane up" })
end

register_vscode_keymaps()

vim.api.nvim_create_autocmd("User", {
  pattern = "LazyDone",
  once = true,
  callback = register_vscode_keymaps,
})

