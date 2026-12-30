# Neovim markdown (Obsidian-safe) — implementation

**Spec:** [2026-04-22-nvim-markdown-obsidian-safe-design.md](../specs/2026-04-22-nvim-markdown-obsidian-safe-design.md)

## Done

| Piece | Location |
| ----- | -------- |
| `vault_root` / `path_in_vault` | `nvim/lua/lib/vault_path.lua` |
| Obsidian uses shared module | `nvim/lua/plugins/obsidian.lua` |
| Tree-sitter `markdown` + `markdown_inline` | `nvim/lua/plugins/treesitter.lua` |
| `mdformat` on save, skip vault + quarto | `nvim/lua/plugins/conform.lua` |
| `render-markdown` + `latex` + `ignore` vault | `nvim/lua/plugins/render-markdown.lua` |
| Mason `mdformat` binary | `mason.setup.ensure_installed` in `lsp-zero.lua` |
| `marksman`, stop in vault in `on_attach` | `lsp-zero.lua` `mason-lspconfig` handler |
| Lockfile | `nvim/lazy-lock.json` via `Lazy! sync` |

## Post-install (user)

1. **Mason:** run `:Mason` → install `mdformat` and `marksman` if not already installed.
2. **Math in buffer (optional):** `brew install utftex` and/or a `latex2text` provider so `render-markdown` LaTeX converters succeed.
3. **Tree-sitter:** `:TSUpdate` or restart after first load so `markdown` parsers install.

## Verify

- Non-vault `*.md`: open file → `render-markdown` attaches, `:LspInfo` shows `marksman` (or stopped then no client after save — check non-vault path).
- Vault `*.md` under `OBSIDIAN_VAULT` / `~/Desktop/Self/SecondBrain`: `obsidian` loads, `:LspInfo` has no `marksman` (client stopped), no render-markdown (ignore returns true), format on save does not run.
