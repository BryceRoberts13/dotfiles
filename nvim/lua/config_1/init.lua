require("config_1.remaps")
require("config_1.set")
require("config_1.markdown")
require("config_1.lazy")

-- Neovim sets 'readonly' when it thinks the file isn't writable; occasionally this is wrong for
-- normal files (e.g. some markdown setups). Clear it only when the path is actually writable and
-- we are not in obsidian.nvim's read-only help wiki buffers.
local fix_ro = vim.api.nvim_create_augroup("config_clear_spurious_readonly", { clear = true })
vim.api.nvim_create_autocmd("BufEnter", {
  group = fix_ro,
  callback = function(ev)
    local buf = ev.buf
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
        return
      end
      local path = vim.api.nvim_buf_get_name(buf)
      if path == "" or vim.b[buf].obsidian_help then
        return
      end
      if vim.bo[buf].readonly and vim.fn.filewritable(path) == 1 then
        vim.bo[buf].readonly = false
      end
    end)
  end,
})
