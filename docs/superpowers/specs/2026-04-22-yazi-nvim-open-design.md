# Yazi: open textish files in nvim (approach 1)

**Status:** Approved 2026-04-22. **Implementation:** override `[opener] edit` only; rely on Yazi default `[open]` rules (see [yazi-default.toml](https://github.com/sxyazi/yazi/blob/shipped/yazi-config/preset/yazi-default.toml)).

**Goal:** Primary `open` (e.g. `o` / Enter) uses **nvim** for built-in “text / code” MIME paths (`text/*`, JSON, JS, empty inode, etc.) and **macOS `open`** (or `play` for A/V) for images, video, audio, PDFs, and the catch-all `*`.

**Change:** In `yazi/yazi.toml`, set `[opener] edit` to `nvim %s` with `block = true` and `for = "unix"` (covers macOS Homebrew Yazi). Replaces default `${EDITOR:-vi}` for that opener; other openers (`play`, `open`, `reveal`, …) stay on preset defaults.

**Not in scope:** `prepend_rules` for odd MIMEs (e.g. XML as non-text) — add later if a real file type misroutes to `open`.

**Verify:** In Yazi, Tab **spot** a `.md` and a `.png`; confirm first opener is nvim for text, `open` for image. Optional: `yazi` then open a small `.txt` and exit.

**Note:** Folders: preset has `*/` with `use = [ "edit", "open", "reveal" ]` — `open` on a **directory** can hit nvim first; normal navigation uses `l` / `enter`, not `o` on dirs.
