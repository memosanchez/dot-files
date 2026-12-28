#!/usr/bin/env bash

# Put back the settings that exist only on this machine.
#
# Claude Code saves some choices into ~/.claude/settings.json itself, such as
# the /model and /effort picks, and the sync replaces that whole file. This
# merges the replaced file under the new one: the repo wins on every setting it
# has, lists included, and anything only the machine has stays. Exits 0 without
# failing the caller when there is nothing to merge or the merge fails.
#
# Usage:
#   keep-machine-settings.sh <replaced> <settings>
#
#   replaced  the settings.json the sync just backed up; skipped when missing
#   settings  the live settings.json, holding the repo's version
#
# Both paths are arguments so the script can be exercised against fixture
# files; see tests/keep-machine-settings-test.sh.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $(basename "$0") <replaced> <settings>" >&2
  exit 64
fi
replaced="$1"
settings="$2"

[ -f "$replaced" ] || exit 0

if merged="$(jq -s '.[0] * .[1]' "$replaced" "$settings" 2>/dev/null)"; then
  printf '%s\n' "$merged" > "$settings"
else
  echo "   ⚠️  Couldn't keep this machine's own Claude settings. They're in $replaced."
fi
