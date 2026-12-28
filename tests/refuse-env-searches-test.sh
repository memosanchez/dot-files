#!/usr/bin/env bash

# Tests for the PreToolUse hook in claude/settings.json: each case hands it the
# JSON Claude Code would send and reads back its decision. The commands are
# never run, so a $( ) in single quotes is meant to stay as it is.
# shellcheck disable=SC2016
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
claude_directory="${script_directory}/../claude"
hook="$(jq -r '.hooks.PreToolUse[]? | select(.matcher == "Bash").hooks[].command' "$claude_directory/settings.json")"

test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
ln -s "$claude_directory" "$test_root/.claude"

tests=0
failures=0

# Print the hook's decision on a Bash command: "deny", or "none" when it stays
# out of the way
decision() {
  local output
  output="$(jq -n --arg command "$1" '{tool_name: "Bash", tool_input: {command: $command}}' \
    | HOME="$test_root" sh -c "$hook")" || { echo "exit $?"; return; }
  if [ -z "$output" ]; then echo "none"; else
    jq -r '.hookSpecificOutput.permissionDecision' <<<"$output"
  fi
}

assert_decision() {
  local expected="$1" command="$2" actual
  tests=$((tests + 1))
  actual="$(decision "$command")"
  if [ "$expected" = "$actual" ]; then
    echo "✅ $expected: $command"
  else
    echo "❌ $command"
    echo "   expected: $expected"
    echo "   actual:   $actual"
    failures=$((failures + 1))
  fi
}
refuses() { assert_decision "deny" "$1"; }
allows() { assert_decision "none" "$1"; }

echo "— searches of a whole folder —"
refuses 'grep -rn needle /repo/apps'
refuses 'grep -nER "a|b" /repo/apps'
refuses 'grep needle /repo --recursive'
refuses 'cat notes.txt && /usr/bin/egrep -r needle /repo | head'
refuses 'found="$(grep -rl "two words" /repo)"'
refuses $'# don\'t miss any\ngrep \\\n  -r needle /repo'
refuses 'echo "$(grep -c "a b" notes.txt)"; grep -rn "a b" /repo'
refuses 'rg -n --hidden needle /repo'
refuses 'rg -uu needle /repo'

echo "— searches that leave some .env files in —"
refuses "grep -rn --exclude='.env' needle /repo"
refuses "grep -rn --exclude='.env.*' needle /repo"
refuses "grep -rn --include='*' needle /repo"
refuses "grep -rn --include='*.ts' --include='.env*' needle /repo"
refuses "grep -rn --include='*.local' needle /repo"
refuses "grep -rn --include='*.ts' needle /repo; grep -rn needle /repo"

echo "— searches that can't reach a .env file —"
allows "grep -rn --exclude='.env*' needle /repo"
allows 'grep -rn needle /repo --exclude=".env" --exclude=".env.*"'
allows "grep -rn --include='*.ts' --include=\"*.tsx\" needle /repo"
allows 'grep -rn --include=*.{ts,tsx} needle /repo'
allows "rg --hidden -g '!.env*' needle /repo"
allows 'rg needle /repo/.github'

echo "— not a search of a folder —"
allows 'ls -la /repo'
allows 'grep -n "process.env" /repo/file.txt'
allows 'git log --oneline | grep -i needle | sort -r'
allows 'grep -n "rm -r" /repo/setup.sh'
allows 'rg "foo --hidden bar" /repo'

echo ""
echo "$tests tests, $failures failure(s)"
[ "$failures" -eq 0 ] || exit 1
