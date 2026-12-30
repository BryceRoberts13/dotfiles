-- Load obsidian only for markdown under the vault (see init). Avoid lazy `cond` — it runs at
-- startup with the wrong buffer and can disable the plugin for the whole session.
local vault_path = require("lib.vault_path")

--- Ripgrep exclusions when the effective search root is wide (macOS Library / cloud paths).
local MACOS_RG_GLOBS = {
  "**/Library/Containers/**",
  "**/Library/Group Containers/**",
  "**/Library/Application Support/MobileSync/**",
  "**/Library/Caches/**",
}

local function patch_obsidian_rg_on_macos()
  if vim.fn.has("mac") ~= 1 then
    return
  end
  local search = require("obsidian.search")
  if search._rg_globs_patched then
    return
  end
  search._rg_globs_patched = true

  local globs = MACOS_RG_GLOBS
  local function with_excludes(opts)
    opts = vim.deepcopy(opts or {})
    opts.exclude = vim.deepcopy(opts.exclude or {})
    vim.list_extend(opts.exclude, globs)
    return opts
  end

  local bs, bf, bg = search.build_search_cmd, search.build_find_cmd, search.build_grep_cmd
  search.build_search_cmd = function(dir, term, opts)
    return bs(dir, term, with_excludes(opts))
  end
  search.build_find_cmd = function(path, term, opts)
    return bf(path, term, with_excludes(opts))
  end
  search.build_grep_cmd = function(opts)
    return bg(with_excludes(opts))
  end
end

return {
  "obsidian-nvim/obsidian.nvim",
  version = "*",
  lazy = true,
  init = function()
    local group = vim.api.nvim_create_augroup("obsidian_vault_lazy_load", { clear = true })
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
      group = group,
      callback = function(ev)
        local path = vim.api.nvim_buf_get_name(ev.buf or 0)
        if path ~= "" and vault_path.path_in_vault(path) then
          require("lazy").load({ plugins = { "obsidian.nvim" } })
        end
      end,
    })
  end,
  dependencies = { "nvim-lua/plenary.nvim" },
  config = function()
    local bufname = vim.api.nvim_buf_get_name(0)
    if not vault_path.path_in_vault(bufname) then
      return
    end

    local vault = vault_path.vault_root()
    -- FileType may have fired before this config runs (lazy load on BufReadPost). obsidian.nvim
    -- checks conceallevel on BufEnter — set it before setup so the one-shot warning does not fire.
    local conceal = vim.api.nvim_create_augroup("obsidian_markdown_conceal", { clear = true })
    --- conceallevel is window-local; set it on every window showing `buf`.
    local function set_conceallevel_for_buf(buf, level)
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_buf(win) == buf then
          vim.api.nvim_set_option_value("conceallevel", level, { win = win })
        end
      end
    end
    local function conceal_vault_markdown(ev)
      local b = ev and ev.buf or vim.api.nvim_get_current_buf()
      local name = vim.api.nvim_buf_get_name(b)
      if not vault_path.path_in_vault(name) then
        return
      end
      local ft = vim.bo[b].filetype
      if ft == "markdown" or ft == "quarto" or vim.endswith(name, ".md") or vim.endswith(name, ".qmd") then
        set_conceallevel_for_buf(b, 2)
      end
    end
    vim.api.nvim_create_autocmd("FileType", {
      group = conceal,
      pattern = { "markdown", "quarto" },
      callback = conceal_vault_markdown,
    })
    conceal_vault_markdown()

    require("obsidian").setup({
      -- render-markdown.nvim uses the same buffer; obsidian.nvim UI extmarks conflict with it.
      ui = { enable = false },
      workspaces = { { name = "vault", path = vault } },
      link = { style = "wiki" },
      -- Title slugs like getting-grounded.md, matching the rest of the vault.
      note_id_func = require("obsidian.builtin").title_id,
      legacy_commands = false,
      completion = { nvim_cmp = true },
      picker = { name = "telescope.nvim" },
      callbacks = { post_setup = patch_obsidian_rg_on_macos },
    })

    -- Lazy-load runs setup after the vault buffer already has markdown/quarto filetype, so
    -- obsidian.nvim's FileType handler never ran and buffer-local <CR> (smart_action) was never
    -- registered. Re-emit FileType + BufEnter once for this buffer when not yet attached.
    local buf = vim.api.nvim_get_current_buf()
    local ft = vim.bo[buf].filetype
    if
      (ft == "markdown" or ft == "quarto")
      and vault_path.path_in_vault(vim.api.nvim_buf_get_name(buf))
      and not vim.b[buf].obsidian_buffer
    then
      -- nvim_exec_autocmds forbids pattern + buffer together; run inside buf so FileType matches abuf.
      vim.api.nvim_buf_call(buf, function()
        vim.api.nvim_exec_autocmds("FileType", { pattern = ft })
        vim.api.nvim_exec_autocmds("BufEnter", {})
      end)
    end
  end,
}
