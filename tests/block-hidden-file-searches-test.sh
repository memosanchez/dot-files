#!/usr/bin/env bash

# Tests for claude/hooks/block-hidden-file-searches.sh: each case hands the
# hook the JSON Claude Code would send and reads back its decision. The
# commands are never run, so a $( ) in single quotes is meant to stay as it is.
# shellcheck disable=SC2016
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
subject="${script_directory}/../claude/hooks/block-hidden-file-searches.sh"

tests=0
failures=0

# Print the hook's decision on a Bash command: "deny", or "none" when it stays
# out of the way
decision() {
  local output
  output="$(jq -n --arg command "$1" \
    '{hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: {command: $command}}' \
    | "$subject")" || { echo "exit $?"; return; }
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
denies() { assert_decision "deny" "$1"; }
ignores() { assert_decision "none" "$1"; }

echo "— recursive grep —"
denies 'grep -rn needle /repo/apps'
denies 'grep -nER "a|b" /repo/apps'
denies 'grep needle /repo --recursive'
denies '/usr/bin/egrep -r needle /repo'
denies 'cat notes.txt && grep -r needle /repo | head'
denies 'LC_ALL=C timeout 60 grep -r needle /repo'
denies 'if grep -rq needle /repo; then echo yes; fi'
denies 'found="$(grep -rl "two words" /repo)"'
denies $'# don\'t miss any\ngrep -r needle /repo'
denies $'grep \\\n  -r needle /repo'

echo "— not a recursive grep —"
ignores 'ls /repo'
ignores 'grep -n needle /repo/file.txt'
ignores 'git log --oneline | grep -i needle | sort -r'
ignores 'grep -er /repo/file.txt'
ignores 'grep -- -r /repo/file.txt'
ignores 'git grep -r needle'
ignores 'git commit -m "stop using grep -r here"'
ignores 'git commit -m "say that \`grep -r\` is refused"'
ignores "grep -n -e '-r' /repo/setup.sh"
ignores "ssh host 'cd /srv; grep -r needle .'"
ignores 'docker exec app grep -r needle /srv'
ignores $'cat > notes.md <<\'END\'\nRun this:\ngrep -r needle .\nEND'

echo "— rg told to include hidden files —"
denies 'rg --hidden needle /repo'
denies 'rg -n. needle /repo'
denies 'rg -uu needle /repo'
denies 'rg -u -u needle /repo'
denies 'rg --unrestricted -u needle /repo'
denies 'rg -g "*" needle /repo'
denies 'rg -g "apps/**" needle /repo'
denies "rg --glob='.env*' needle /repo"
denies 'rg -ng "*.{env,ts}" needle /repo'
denies 'rg needle /repo --iglob "*.local"'
denies 'rg -tsh needle /repo'
denies 'rg --type sh needle /repo'
denies 'rg -tall needle /repo'
denies 'rg -g .env.production needle /repo'

echo "— rg as it comes —"
ignores 'rg needle /repo'
ignores 'rg -u needle /repo'
ignores 'rg --no-ignore needle /repo/node_modules'
ignores 'rg needle /repo/.github'
ignores 'rg -g "*.ts" -g "*.{js,jsx}" needle /repo'
ignores 'rg -g "!*.test.ts" -g "!.env*" needle /repo'
ignores 'rg -t ts needle /repo'
ignores 'rg -e.hidden /repo/src'
ignores 'rg -r replacement needle /repo'
ignores 'rg "foo --hidden bar" /repo'
ignores "rg -e '--hidden' /repo/docs"

echo ""
echo "$tests tests, $failures failure(s)"
[ "$failures" -eq 0 ] || exit 1
