# JankyBorders Implementation Plan

> **For agentic workers:** Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Install JankyBorders via Homebrew, add a versioned `bordersrc`, and run it with `brew services`.

**Architecture:** Single `borders` user process started by Homebrew’s service wrapper; config is a shell script that invokes `borders` with option array (upstream pattern). No integration with AeroSpace.

**Tech Stack:** Homebrew (`FelixKratz/formulae`), `borders` CLI, `brew services`.

---

### Task 1: Config file

**Files:**
- Create: `borders/bordersrc` (executable)
- Source: [JankyBorders README](https://github.com/FelixKratz/JankyBorders) example `bordersrc`

- [x] Add `borders/bordersrc` with `#!/bin/bash`, `options=(...)`, `borders "${options[@]}"`, `chmod +x`.

### Task 2: Install and service

- [x] `brew tap FelixKratz/formulae && brew install borders`
- [x] `brew services start felixkratz/formulae/borders` (full formula name per `brew` caveats)

### Task 3: Verify

- [x] `which borders` → `/opt/homebrew/bin/borders`; `launchctl` shows `homebrew.mxcl.borders` running.
- [ ] Optional: `man borders` or `borders --help` if available.

### Task 4: Commit

- [x] Commit spec, plan, and `borders/bordersrc`.
