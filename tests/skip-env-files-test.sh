#!/usr/bin/env bash

# Tests for the SessionStart hook in claude/settings.json: searches fixture
# files in a temp directory the way Claude Code does. Needs `claude`, whose own
# grep is the one the hook adjusts.
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
claude_directory="${script_directory}/../claude"
hook="$(jq -r '.hooks.SessionStart[].hooks[].command' "$claude_directory/settings.json")"

test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
session_env="$test_root/session-env.sh"
ln -s "$claude_directory" "$test_root/.claude"

mkdir -p "$test_root/app/.config"
for file in .env .env.e .env.e2e .env.local .envrc .env.example .env.example.web .config/ci.yml main.ts; do
  echo "API_KEY=made-up" > "$test_root/app/$file"
done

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

claude_bin="$(command -v claude)" \
  || { echo "❌ claude not installed"; exit 1; }
export HOME="$test_root"

# The start of Claude Code's own grep function, from ~/.claude/shell-snapshots
claude_grep="grep() { ARGV0=ugrep '$claude_bin' -G --ignore-files --hidden -I \"\$@\"; }"

# Run a command as Claude Code's Bash tool does: its grep function, then the
# lines the hook saved, then the command. Prints the sorted output on one line.
in_session() {
  (cd "$test_root" && zsh -f -c "$claude_grep
    source '$session_env'
    $1" 2>&1 | sort | xargs)
}

# Run the hook as a session start does, adding its lines to $session_env
start_session() { CLAUDE_ENV_FILE="$session_env" sh -c "$hook"; }

: > "$session_env"
assert_equals "app/.config/ci.yml app/.env app/.env.e app/.env.e2e app/.env.example app/.env.example.web app/.env.local app/.envrc app/main.ts" \
  "$(in_session 'grep -rl API_KEY app')" "without the hook, grep finds .env files"

start_session
safe="app/.config/ci.yml app/.env.example app/.env.example.web app/main.ts"

echo "— grep —"
assert_equals "$safe" "$(in_session 'grep -rl API_KEY app')" "skips .env files in a folder"
assert_equals "$safe" "$(in_session "grep -rl --include='*' API_KEY app")" "skips them when told to include everything"
assert_equals "1" "$(in_session 'echo API_KEY | grep -c API_KEY')" "still filters another command's output"

echo "— rg —"
assert_equals "app/main.ts" "$(in_session 'rg -l API_KEY app')" "still skips every hidden file by default"
assert_equals "$safe" "$(in_session 'rg -l -uu API_KEY app')" "skips .env files with -uu"
assert_equals "app/.config/ci.yml app/.env.example app/.env.example.web" \
  "$(in_session "rg -l --hidden -g '!*.ts' API_KEY app")" "skips them alongside another exclusion"

echo "— a session that starts more than once —"
# SessionStart also runs on resume, /clear and compaction, and adds its lines again
start_session
assert_equals "$safe" "$(in_session 'grep -rl API_KEY app')" "grep still works"

echo "— a different grep —"
# Claude Code hands some searches to the system's grep
claude_grep='grep() { : ugrep; /usr/bin/grep "$@"; }'
assert_equals "$safe" "$(in_session 'grep -rl API_KEY app')" "skips the same files in the system's grep"
claude_grep='grep() { rg "$@"; }'
assert_equals "API_KEY" "$(in_session 'echo API_KEY | grep API_KEY')" "leaves another tool alone"

echo ""
echo "$tests tests, $failures failure(s)"
[ "$failures" -eq 0 ] || exit 1
