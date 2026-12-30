# Design: README vs committed todos

## Goal

Keep `README.md` focused on GitHub-facing documentation (clone, bootstrap, what is included, how to update, what is gitignored). Track personal backlog in a separate file that remains in version control.

## Decisions

- **Backlog file:** `todos.md` at repo root (easy to find, same visibility as old README section).
- **README pointer:** One line after the “Excluded” section linking to `todos.md` so future-you knows where the list lives without a noisy “Maintainer” block.
- **Content:** Move the existing checkbox list verbatim from `README.md` into `todos.md`; no change to item wording in this pass.

## Non-goals

- Hiding todos from the repo (still committed).
- Automating todo sync or tooling.
- Restructuring or prioritizing backlog items.

## Verification

- `README.md` has no `## Changes I want to make` section.
- `todos.md` contains all former checklist lines.
- Link from README to `todos.md` resolves on GitHub.
