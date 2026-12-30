#!/usr/bin/env bash
# Global next/prev workspace (all monitors) via IPC. Bound from Karabiner: Option+n / Option+p.
# Requires: OmniWM IPC on, omniwmctl + jq on PATH (brew paths included below).
# Keep OmniWM hotkeys switchWorkspace.next / switchWorkspace.previous Unassigned.
set -euo pipefail

PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"

dir="${1:-}"
if [[ "$dir" != next && "$dir" != prev ]]; then
  echo "usage: $(basename "$0") next|prev" >&2
  exit 2
fi

command -v omniwmctl >/dev/null || { echo "omniwmctl not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }

payload="$(omniwmctl query workspaces --format json)" || exit 1

target="$(
  jq --arg d "$dir" -r '
    .result.payload.workspaces as $w
    | ($w | sort_by(.number) | map(.number)) as $nums
    | ($w | map(select(.isCurrent == true)) | first | .number) as $cur
    | if ($nums | length) == 0 then error("no workspaces")
      elif $cur == null then error("no current workspace (isCurrent)")
      else ($nums | index($cur)) as $i
      | if $i == null then error("current number not in workspace list")
        else
          (if $d == "next" then (($i + 1) % ($nums | length))
           else (($i + ($nums | length) - 1) % ($nums | length)) end) as $ni
        | $nums[$ni] | tostring
        end
      end
  ' <<<"$payload"
)" || exit 1

exec omniwmctl command switch-workspace anywhere "$target"
