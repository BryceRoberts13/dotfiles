vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- init-w-IDE.lua sets vim.g._in_vscode_ide; vscode-neovim maps these via vscode.action
if not vim.g._in_vscode_ide then
  local function neotree_toggle()
    vim.cmd("Neotree toggle")
  end
  local function map_neotree_sidebar(lhs)
    local opts = { desc = "toggle file tree", noremap = true, silent = true }
    vim.keymap.set("n", lhs, neotree_toggle, opts)
    vim.keymap.set("i", lhs, function()
      vim.cmd.stopinsert()
      neotree_toggle()
    end, opts)
    vim.keymap.set("v", lhs, function()
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
      neotree_toggle()
    end, opts)
  end
  -- GUI: <D-k> / <D-M-h>. Terminals send private CSI sequences (see alacritty/ghostty);
  -- avoid control-byte sentinels because they collide with Vim's built-in Ctrl-key decoding.
  map_neotree_sidebar("<D-k>")
  map_neotree_sidebar("\27[999;203u")
  map_neotree_sidebar("<D-M-h>")
  map_neotree_sidebar("\27[999;204u")
  vim.keymap.set("n", "<C-o>", neotree_toggle, { desc = "toggle file tree", noremap = true, silent = true })
  vim.keymap.set("n", "<leader>pv", neotree_toggle, { desc = "toggle file tree" })
  vim.keymap.set("n", "<leader>zig", "<cmd>LspRestart<cr>")
end

vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv")

vim.keymap.set("n", "J", "mzJ`z")
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")

-- greatest remap ever
vim.keymap.set("x", "<leader>p", [["_dP]])

-- next greatest remap ever : asbjornHaland
vim.keymap.set({"n", "v"}, "<leader>y", [["+y]])
vim.keymap.set("n", "<leader>Y", [["+Y]])

vim.keymap.set({"n", "v"}, "<leader>d", [["_d]])

-- paste on a new line below / above (forces linewise even for characterwise yanks/clipboard)
local function put_line(above)
  local opts = { bang = above }
  local reg = vim.v.register
  if reg ~= '"' and reg ~= "" then
    opts.reg = reg
  end
  for _ = 1, vim.v.count1 do
    vim.cmd.put(opts)
  end
end
vim.keymap.set("n", "]p", function() put_line(false) end, { desc = "paste on new line below" })
vim.keymap.set("n", "[p", function() put_line(true) end, { desc = "paste on new line above" })

vim.keymap.set("n", "<C-h>", "<cmd>TmuxNavigateLeft<CR>", { desc = "window left" })
vim.keymap.set("n", "<C-l>", "<cmd>TmuxNavigateRight<CR>", { desc = "window right" })
vim.keymap.set("n", "<C-j>", "<cmd>TmuxNavigateDown<CR>", { desc = "window down" })
vim.keymap.set("n", "<C-k>", "<cmd>TmuxNavigateUp<CR>", { desc = "window up" })

-- macOS: Option+Backspace / Option+Delete → delete previous word (insert)
vim.keymap.set("i", "<M-BS>", "<C-w>", { desc = "delete word backward" })
vim.keymap.set("i", "<M-Del>", "<C-w>", { desc = "delete word backward" })

-- Cmd+chords (GUI). Terminal: Alacritty/Ghostty send \vB / \vD (see alacritty.toml).
local function cmdline_kill_maps(lhs, rhs_n, rhs_i, rhs_v)
  vim.keymap.set("n", lhs, rhs_n, { desc = "delete whole line", noremap = true })
  vim.keymap.set("i", lhs, rhs_i, { desc = "delete whole line", noremap = true })
  vim.keymap.set("v", lhs, rhs_v, { desc = "delete whole line", noremap = true })
end
cmdline_kill_maps("<D-BS>", '"_dd', '<C-o>"_S', '"_d')
cmdline_kill_maps("<D-Del>", '"_dd', '<C-o>"_S', '"_d')
cmdline_kill_maps("\11B", '"_dd', '<C-o>"_S', '"_d')
cmdline_kill_maps("\11D", '"_dd', '<C-o>"_S', '"_d')

-- macOS Cmd+C → system clipboard (+ register). GUI Neovim / Neovide send <D-c>.
-- vscode-neovim: skip; editor owns copy.
if vim.fn.has("clipboard") == 1 and not vim.g._in_vscode_ide then
  vim.keymap.set({ "v", "x" }, "<D-c>", '"+y', { desc = "copy to system clipboard" })
  vim.keymap.set("n", "<D-c>", '"+yy', { desc = "copy line to system clipboard" })
end
