#!/usr/bin/env bash

# Tests for scripts/keep-machine-settings.sh, exercised against fixture files
# in a temp directory. The real ~/.claude/settings.json is never touched.
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
subject="${script_directory}/../scripts/keep-machine-settings.sh"

test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
replaced="$test_root/replaced.json"
settings="$test_root/settings.json"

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

# Run the subject and record its exit status in $status
run_subject() {
  status=0
  output="$("$subject" "$replaced" "$settings" 2>&1)" || status=$?
}

setting() { jq -c "$1" "$settings"; }

echo "— a machine with its own settings —"
cat > "$replaced" <<'JSON'
{
  "model": "opus",
  "modelSettings": {"claude-opus-5-6": {"effortLevel": "high"}},
  "cleanupPeriodDays": 30,
  "permissions": {"deny": ["Bash(old:*)"]},
  "enabledPlugins": {"mine@market": true, "shared@market": true}
}
JSON
cat > "$settings" <<'JSON'
{
  "cleanupPeriodDays": 90,
  "permissions": {"deny": ["Bash(new:*)"]},
  "enabledPlugins": {"shared@market": false}
}
JSON
run_subject
assert_equals "0" "$status" "exits 0"
assert_equals '"high"' "$(setting '.modelSettings["claude-opus-5-6"].effortLevel')" "keeps a saved effort level"
assert_equals '"opus"' "$(setting '.model')" "keeps a saved model"
assert_equals "90" "$(setting '.cleanupPeriodDays')" "the repo wins on a setting both have"
assert_equals '["Bash(new:*)"]' "$(setting '.permissions.deny')" "the repo's list replaces the machine's"
assert_equals '{"mine@market":true,"shared@market":false}' "$(setting '.enabledPlugins')" \
  "keeps the machine's own plugin beside the repo's"

echo "— nothing was replaced —"
rm "$replaced"
echo '{"a": 1}' > "$settings"
run_subject
assert_equals "0" "$status" "exits 0"
assert_equals '{"a": 1}' "$(cat "$settings")" "leaves the settings alone"

echo "— the replaced file is not valid JSON —"
echo '{"model": ' > "$replaced"
run_subject
assert_equals "0" "$status" "exits 0 so setup carries on"
assert_equals '{"a": 1}' "$(cat "$settings")" "leaves the repo's settings in place"
warned=""
grep -qF "$replaced" <<<"$output" && warned=1
assert_equals "1" "$warned" "says where the replaced settings are"

echo ""
echo "$tests tests, $failures failure(s)"
[ "$failures" -eq 0 ] || exit 1
