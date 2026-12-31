-- Clean window defaults and prose helpers for Markdown / Quarto buffers.
local M = {}

local group = vim.api.nvim_create_augroup("config_markdown_defaults", { clear = true })

local PROSE_FILETYPES = {
  markdown = true,
  quarto = true,
}

local function is_prose_buf(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.bo[buf].buftype == ""
    and PROSE_FILETYPES[vim.bo[buf].filetype] == true
end

local function apply_prose_window_opts(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end

  local is_prose = PROSE_FILETYPES[vim.bo[buf].filetype] == true
  -- Count "> " as a list marker, so wrapped quote lines are indented and the bar doesn't cover their text.
  local quote = [[\|^\s*\%(>\s\?\)\+]]
  if is_prose and not vim.bo[buf].formatlistpat:find(quote, 1, true) then
    vim.bo[buf].formatlistpat = vim.bo[buf].formatlistpat .. quote
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == buf then
      local is_float = vim.api.nvim_win_get_config(win).relative ~= ""
      if not is_float then
        vim.wo[win].colorcolumn = is_prose and "" or "80"
        vim.wo[win].signcolumn = is_prose and "auto" or "yes"
      end
      vim.wo[win].breakindentopt = is_prose and "list:-1" or ""
    end
  end
end

--- Force a full Treesitter re-parse (including markdown_inline / latex injections)
--- and re-run render-markdown.nvim to clear stale conceal/highlight state.
function M.refresh_buffer(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  local ok_parser, parser = pcall(vim.treesitter.get_parser, buf)
  if ok_parser and parser then
    parser:invalidate(true)
    parser:parse(true)
  end

  local ok_rm, rm = pcall(require, "render-markdown")
  if ok_rm and type(rm.render) == "function" then
    pcall(rm.render)
  end
end

--- True when the byte at `pos` is preceded by an odd number of backslashes.
local function is_escaped(s, pos)
  local count = 0
  local i = pos - 1
  while i >= 1 and s:byte(i) == 92 do -- '\\'
    count = count + 1
    i = i - 1
  end
  return (count % 2) == 1
end

--- Find the next unescaped occurrence of `needle` (2-byte delimiter like `\)` or `\]`)
--- starting at byte index `start_pos`.
local function find_unescaped_delim(s, needle, start_pos)
  local i = start_pos
  while true do
    local found = s:find(needle, i, true)
    if not found then
      return nil
    end
    if not is_escaped(s, found) then
      return found
    end
    i = found + 1
  end
end

local INVISIBLE_CHARS = {
  "\226\128\139", -- U+200B ZERO WIDTH SPACE
  "\226\128\140", -- U+200C ZERO WIDTH NON-JOINER
  "\226\128\141", -- U+200D ZERO WIDTH JOINER
  "\226\129\160", -- U+2060 WORD JOINER
  "\239\187\191", -- U+FEFF ZERO WIDTH NO-BREAK SPACE / BOM
}
local NBSP = "\194\160" -- U+00A0 NO-BREAK SPACE

--- Clean invisible copy-paste gremlins and convert inline `\(...\)` and single-line `\[...\]`
--- math delimiters inside a prose segment (outside code spans/blocks).
local function clean_prose_segment(seg)
  local math_count = 0
  local invisible_count = 0

  for _, seq in ipairs(INVISIBLE_CHARS) do
    local n
    seg, n = seg:gsub(seq, "")
    invisible_count = invisible_count + n
  end
  do
    local n
    seg, n = seg:gsub(NBSP, " ")
    invisible_count = invisible_count + n
  end

  local out = {}
  local i = 1
  local len = #seg
  while i <= len do
    local two = seg:sub(i, i + 1)
    if (two == "\\(" or two == "\\[") and not is_escaped(seg, i) then
      local close = (two == "\\(") and "\\)" or "\\]"
      local wrap = (two == "\\(") and "$" or "$$"
      local close_pos = find_unescaped_delim(seg, close, i + 2)
      if close_pos then
        local inner = vim.trim(seg:sub(i + 2, close_pos - 1))
        if inner ~= "" then
          out[#out + 1] = wrap .. inner .. wrap
          math_count = math_count + 1
          i = close_pos + 2
        else
          out[#out + 1] = two
          i = i + 2
        end
      else
        out[#out + 1] = two
        i = i + 2
      end
    else
      out[#out + 1] = seg:sub(i, i)
      i = i + 1
    end
  end

  return table.concat(out), math_count, invisible_count
end

--- Transform a single non-fenced prose line while preserving inline code spans (`...`).
local function clean_line_preserving_code(line)
  local out = {}
  local math_total = 0
  local inv_total = 0
  local i = 1
  local len = #line

  while i <= len do
    local tick = line:find("`", i, true)
    if not tick then
      local cleaned, mc, ic = clean_prose_segment(line:sub(i))
      out[#out + 1] = cleaned
      math_total = math_total + mc
      inv_total = inv_total + ic
      break
    end

    if tick > i then
      local cleaned, mc, ic = clean_prose_segment(line:sub(i, tick - 1))
      out[#out + 1] = cleaned
      math_total = math_total + mc
      inv_total = inv_total + ic
    end

    -- Measure opening backtick run length
    local tick_end = tick
    while tick_end < len and line:byte(tick_end + 1) == 96 do
      tick_end = tick_end + 1
    end
    local run_len = tick_end - tick + 1

    -- Search for matching closing backtick run of exact length `run_len`
    local search_pos = tick_end + 1
    local close_start, close_end
    while search_pos <= len do
      local next_tick = line:find("`", search_pos, true)
      if not next_tick then
        break
      end
      local next_end = next_tick
      while next_end < len and line:byte(next_end + 1) == 96 do
        next_end = next_end + 1
      end
      if (next_end - next_tick + 1) == run_len then
        close_start, close_end = next_tick, next_end
        break
      end
      search_pos = next_end + 1
    end

    if close_start then
      out[#out + 1] = line:sub(tick, close_end)
      i = close_end + 1
    else
      -- Unclosed backtick run; emit literally and continue scanning
      out[#out + 1] = line:sub(tick, tick_end)
      i = tick_end + 1
    end
  end

  return table.concat(out), math_total, inv_total
end

--- Clean an array of markdown lines. Returns new_lines, stats { math, invisible, changed }.
function M.clean_lines(lines)
  local new_lines = {}
  local math_total = 0
  local inv_total = 0
  local changed = false

  -- Detect YAML frontmatter at top of file
  local start_idx = 1
  if #lines >= 3 and lines[1]:match("^%-%-%-%s*$") then
    for idx = 2, #lines do
      if lines[idx]:match("^%-%-%-%s*$") or lines[idx]:match("^%.%.%.%s*$") then
        for k = 1, idx do
          new_lines[k] = lines[k]
        end
        start_idx = idx + 1
        break
      end
    end
  end

  local in_fence = false
  local fence_char = nil
  local fence_len = 0
  local in_display_math = false

  for idx = start_idx, #lines do
    local line = lines[idx]

    if in_fence then
      new_lines[idx] = line
      local close_fence = line:match("^[%s>]*(" .. fence_char .. "+)%s*$")
      if close_fence and #close_fence >= fence_len then
        in_fence = false
        fence_char = nil
        fence_len = 0
      end
    else
      local open_fence = line:match("^[%s>]*([`~][`~][`~]+)")
      if open_fence and not in_display_math then
        in_fence = true
        fence_char = open_fence:sub(1, 1)
        fence_len = #open_fence
        new_lines[idx] = line
      elseif in_display_math then
        -- Check for standalone or trailing `\]` closing a multi-line display block
        local prefix_close = line:match([=[^([%s>]*)\%]%s*$]=])
        local replaced = line
        if prefix_close then
          replaced = prefix_close .. "$$"
          in_display_math = false
        else
          local pos = find_unescaped_delim(line, "\\]", 1)
          if pos and line:sub(pos + 2):match("^%s*$") then
            replaced = line:sub(1, pos - 1) .. "$$"
            in_display_math = false
          end
        end
        if replaced ~= line then
          changed = true
        end
        new_lines[idx] = replaced
      else
        -- Check for multi-line display math opener (`\[` without closing `\]` on same line)
        local prefix, rest = line:match([=[^([%s>]*)\%[(.*)$]=])
        if prefix and not find_unescaped_delim(rest, "\\]", 1) then
          local trimmed_rest = vim.trim(rest)
          local replaced = prefix .. "$$" .. (trimmed_rest ~= "" and (" " .. trimmed_rest) or "")
          in_display_math = true
          math_total = math_total + 1
          changed = true
          new_lines[idx] = replaced
        else
          local cleaned, mc, ic = clean_line_preserving_code(line)
          if cleaned ~= line then
            changed = true
          end
          math_total = math_total + mc
          inv_total = inv_total + ic
          new_lines[idx] = cleaned
        end
      end
    end
  end

  return new_lines, { math = math_total, invisible = inv_total, changed = changed }
end

--- Clean LLM math delimiters and invisible copy-paste chars in `buf`, then refresh rendering.
function M.clean_buffer(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local new_lines, stats = M.clean_lines(lines)

  if stats.changed then
    local win = vim.api.nvim_get_current_win()
    local cursor = (vim.api.nvim_win_get_buf(win) == buf) and vim.api.nvim_win_get_cursor(win) or nil
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, new_lines)
    if cursor then
      local max_line = vim.api.nvim_buf_line_count(buf)
      cursor[1] = math.min(cursor[1], max_line)
      pcall(vim.api.nvim_win_set_cursor, win, cursor)
    end
  end

  M.refresh_buffer(buf)

  local parts = {}
  if stats.math > 0 then
    parts[#parts + 1] = string.format("converted %d math %s", stats.math, stats.math == 1 and "expr" or "exprs")
  end
  if stats.invisible > 0 then
    parts[#parts + 1] = string.format("cleaned %d invisible %s", stats.invisible, stats.invisible == 1 and "char" or "chars")
  end
  if #parts == 0 then
    vim.notify("MarkdownClean: no text changes (refreshed)", vim.log.levels.INFO)
  else
    vim.notify("MarkdownClean: " .. table.concat(parts, ", "), vim.log.levels.INFO)
  end
end

vim.api.nvim_create_user_command("MarkdownClean", function()
  M.clean_buffer(0)
end, { desc = "Normalize LLM math delimiters, strip invisible chars, and refresh markdown rendering" })

vim.api.nvim_create_user_command("MarkdownFixMath", function()
  M.clean_buffer(0)
end, { desc = "Alias for MarkdownClean" })

vim.api.nvim_create_user_command("MarkdownRefresh", function()
  M.refresh_buffer(0)
  vim.notify("MarkdownRefresh: re-parsed treesitter and refreshed render-markdown", vim.log.levels.INFO)
end, { desc = "Force Treesitter re-parse and render-markdown refresh" })

vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
  group = group,
  callback = function(ev)
    apply_prose_window_opts(ev.buf)
    if is_prose_buf(ev.buf) and not vim.b[ev.buf].config_md_keymaps then
      vim.b[ev.buf].config_md_keymaps = true
      vim.keymap.set("n", "<leader>mc", function()
        M.clean_buffer(ev.buf)
      end, { buffer = ev.buf, desc = "markdown: clean LLM math & invisible chars" })
      vim.keymap.set("n", "<leader>mr", function()
        M.refresh_buffer(ev.buf)
      end, { buffer = ev.buf, desc = "markdown: refresh treesitter & render" })
      vim.keymap.set({ "n", "x" }, "j", function()
        return vim.v.count == 0 and "gj" or "j"
      end, { buffer = ev.buf, expr = true, silent = true, desc = "markdown: down by visual line" })
      vim.keymap.set({ "n", "x" }, "k", function()
        return vim.v.count == 0 and "gk" or "k"
      end, { buffer = ev.buf, expr = true, silent = true, desc = "markdown: up by visual line" })
    end
  end,
})

return M
