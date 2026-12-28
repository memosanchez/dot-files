#!/usr/bin/env bash

# Tests for claude/settings.json and the claude/README.md plugin list. Reads
# the repo copies only; nothing in $HOME is touched.
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
settings="${script_directory}/../claude/settings.json"
readme="${script_directory}/../claude/README.md"

tests=0
failures=0

assert_equals() {
  local expected="$1" actual="$2" message="$3"
  tests=$((tests + 1))
  if [ "$expected" = "$actual" ]; then
    echo "✅ $message"
  else
    echo "❌ $message"
    echo "   expected: $(printf '%q' "$expected")"
    echo "   actual:   $(printf '%q' "$actual")"
    failures=$((failures + 1))
  fi
}

jq empty "$settings" \
  || { echo "❌ claude/settings.json does not parse as JSON"; exit 1; }

echo "— README plugin list —"
# The README's Plugins section names every enabledPlugins entry, enabled or
# disabled, as a "- **name**" bullet, and names nothing else.
settings_plugins="$(jq -r '.enabledPlugins | keys[] | split("@")[0]' "$settings" | sort)"
readme_plugins="$(sed -n '/^#### Plugins/,/^#### /p' "$readme" \
  | sed -n 's/^- \*\*\([a-z0-9-]*\)\*\*.*/\1/p' | sort)"
assert_equals "$settings_plugins" "$readme_plugins" \
  "names every enabledPlugins entry, and only those"

echo "— hooks —"
# A hook whose script is missing or not executable only shows a notice, and
# whatever it sets up is missing for the whole session.
while IFS= read -r hook; do
  script="${hook/#\"\$HOME\"\/.claude/${script_directory}/../claude}"
  assert_equals "yes" "$([ -x "$script" ] && echo yes)" "can run $hook"
done < <(jq -r '.hooks[][].hooks[].command' "$settings")

echo "— secret files —"
# Read(**/x) covers only the project a session starts in; Read(//**/x) covers
# every folder on the computer.
assert_equals "" \
  "$(jq -r '.permissions.deny[] | select(test("^(Read|Edit)\\((?!//)"))' "$settings")" \
  "denies Read and Edit of them in every project"

echo "— status line colours —"
statusline="$(jq -r '.statusLine.command' "$settings")"

# Print the ANSI colour code the status line gives a model's name
model_colour() {
  local line
  line="$(printf '{"model":{"display_name":"%s"},"context_window":{"used_percentage":42}}' "$1" \
    | bash -c "$statusline")"
  line="${line#$'\033['}"
  printf '%s' "${line%%m*}"
}

assert_equals "96" "$(model_colour 'Sonnet 5.5')" "Sonnet is cyan"
assert_equals "95" "$(model_colour 'Opus 5.5')" "Opus is magenta"
assert_equals "92" "$(model_colour 'Haiku 5.5')" "Haiku is green"
assert_equals "94" "$(model_colour 'Fable 5.2')" "Fable is blue"
assert_equals "97" "$(model_colour 'Something New')" "an unknown model is white"

echo ""
echo "$tests tests, $failures failure(s)"
[ "$failures" -eq 0 ] || exit 1
