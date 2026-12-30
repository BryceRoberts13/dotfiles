# Neovim — markdown editing (stack D) with Obsidian vault safety — design

**Date:** 2026-04-22  
**Scope:** Neovim config in this repo (`nvim/lua/...`); existing [obsidian plugin](../../../nvim/lua/plugins/obsidian.lua) remains the integration point for the Second Brain / Obsidian vault.

## Problem statement

User wants **fuller markdown support** in Neovim: **syntax** (Tree-sitter), **formatting** (on save or key), **LSP** (lint/links), and **nicer in-buffer rendering** (including **LaTeX math** where the render layer supports it) — but **must not** break the current **obsidian.nvim** flow (lazy-load to vault, `conceallevel`, wiki links, `nvim-cmp`, `FileType` / `BufEnter` re-emit for buffer maps).

## Constraints (non-negotiable)


| Constraint                                                                                                                              | Implication                                                                                                                                    |
| --------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Vault = `OBSIDIAN_VAULT` with fallback to `~/Desktop/Self/SecondBrain` (normalized); only `.md` / `.qmd` under that root load Obsidian. | “Heavy” or conflicting features **gate on path**: same logic as `path_in_vault` today.                                                         |
| **Single source of truth for path checks**                                                                                              | Introduce a small shared module (e.g. `lua/lib/vault_path.lua`: `vault_root`, `path_in_vault`); `obsidian.lua` imports it to avoid rule drift. |
| Obsidian `setup` only in vault; cmp completion for links belongs to Obsidian in vault.                                                  | **No second markdown LSP in vault** (e.g. marksman stopped or never started) unless a later spec proves no duplicate/conflict.                 |
| In-buffer “pretty” render often fights conceal + Obsidian.                                                                              | **Disable pretty renderer in vault**; enable outside vault only.                                                                               |
| Formatters can mangle wiki/special syntax.                                                                                              | **No format-on-save in vault** by default, or only after explicit key — until validated on real notes. Tree-sitter alone is always allowed.    |


## Approach (chosen: path-gated “heavy” features)

- **All markdown** (including vault): add Tree-sitter `markdown` (and `markdown_inline` if required by the installed `nvim-treesitter` API) — highlight/indent only; **low risk** to Obsidian.
- **Outside vault:** enable **conform.nvim** (or equivalent) with a markdown formatter (e.g. `mdformat` from Mason); default format on save for non-vault, subject to “escape hatch” in implementation plan.
- **Outside vault:** add **marksman** or **markdown-oxide** (one primary server per implementation plan) for LSP; **not active** in vault buffers.
- **Outside vault:** add **in-buffer render** (e.g. `render-markdown.nvim` or agreed alternative); **excluded** when `path_in_vault` (path prefix match after normalize). If using `render-markdown.nvim`, turn on its `**latex`** sub-config for `$...$` / `$$...$$` (or plugin-default math fences): converters `utftex` and/or `latex2text` (try in order until one succeeds; see [plugin LaTeX wiki](https://github.com/meanderingprogrammer/render-markdown.nvim/wiki/Latex)). **Math rendering follows the same path gate** — not active in the vault with this renderer, same as the rest of “pretty” mode.
- **Vault:** Obsidian + Tree-sitter + existing remaps/Telescope; no pretty plugin, no extra LSP, conservative formatting policy. **Math in the vault** continues to be whatever Obsidian / the editor does when the plugin is not loaded; this spec does not add a second in-buffer LaTeX layer there.

## LaTeX / math (non-vault in-buffer)


| Piece                | Note                                                                                                                                                                                                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Where**            | Non-vault markdown only, with `render-markdown` (or successor) when `enabled` and not excluded for vault.                                                                                                                                                           |
| **How**              | `require('render-markdown').setup({ latex = { enabled = true, converter = { 'utftex', 'latex2text' }, ... } })` — **implementation plan** sets highlight group and `position` / padding.                                                                            |
| **System deps**      | At least one of `**utftex`** or `**latex2text`** on `PATH` for conversion to plain/Unicode; install via Homebrew or other OS package manager if missing. If neither is installed, inline math may fall back to unstyled or hidden — plan should document the check. |
| **Not in this spec** | A separate **HTML/KaTeX web preview** window (e.g. browser-based preview) — add only if requested later.                                                                                                                                                            |


## Architecture sketch

1. `lua/lib/vault_path.lua` — exports `M.vault_root()` and `M.path_in_vault(path)` matching current behavior in `obsidian.lua` (abs path, `.md`/`.qmd`, under root, directory exists).
2. `obsidian.lua` — use `M.path_in_vault` / `M.vault_root`; keep lazy-load, conceal, re-fire `FileType`/`BufEnter` unchanged in behavior.
3. New / updated plugin modules: `treesitter` (add langs); `conform` (or chosen formatter plugin); LSP (mason-lspconfig or `lspconfig` extension); render plugin with exclude predicate using `require('lib.vault_path').path_in_vault(vim.api.nvim_buf_get_name(0))` or equivalent.
4. Optional: one `LspAttach` (or per-server `on_init`) to **not attach** or **stop** LSP in vault for markdown, so Mason-installed server still exists but does not run in vault.

## Data flow (conceptual)

- **Open `~/notes/foo.md` (not under vault):** TS highlights → LSP + render (including LaTeX when deps present) + format per config.
- **Open vault `.../SecondBrain/x.md`:** TS highlights → Obsidian only; render/LSP/format skipped per gates; **no** in-buffer `render-markdown` LaTeX here.

## Out of scope (this spec)

- Changing Obsidian workspace name, `wiki` link style, or Cmp priority beyond “avoid duplicate sources in vault” (address in plan if needed).
- Migrating from `lsp-zero` to a different LSP stack — only add markdown LSP in a way that fits the existing Mason + `lspconfig` pattern.

## Success criteria

- Vault note: Obsidian load, `conceallevel` behavior, link completion, and buffer maps work as before.
- Non-vault `.md`: Tree-sitter highlighting; formatter + LSP + render (where configured) work without error; **with `utftex` or `latex2text` installed**, a sample `$$...$$` or inline math block **renders** in buffer under `render-markdown` (exact style per `latex` config).
- No duplicate markdown servers in vault (verify with `:LspInfo` in vault buffer).
- Single shared definition of vault path / membership.

## Self-review (2026-04-22)

- No TBD: formatter binary name, exact plugin (render, LSP) left to **implementation plan** (acceptable).
- **Math:** In-buffer via `render-markdown` + `utftex` / `latex2text`; path-gated like rest of render; **updated 2026-04-22** (math addendum).
- **Ambiguity removed:** “pretty” and “extra LSP” explicitly off in vault; table states format policy.
- **Scope:** Single implementation pass in `nvim/` + one shared lib file; fits one plan.