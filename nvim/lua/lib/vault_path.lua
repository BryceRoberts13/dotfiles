local M = {}

local VAULT_FALLBACK = "~/Desktop/Self/SecondBrain"

function M.vault_root()
  local v = vim.env.OBSIDIAN_VAULT
  if v == nil or v == "" then
    v = VAULT_FALLBACK
  end
  return vim.fs.normalize(vim.fn.expand(v))
end

function M.path_in_vault(path)
  if path == "" then
    return false
  end
  local root = M.vault_root()
  if vim.fn.isdirectory(root) == 0 then
    return false
  end
  -- BufReadPost / BufNewFile supply relative ev.file; compare to vault using absolute path.
  local abs_path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
  return (vim.endswith(abs_path, ".md") or vim.endswith(abs_path, ".qmd"))
    and vim.startswith(abs_path, root)
end

return M
