#!/usr/bin/env bash

# Run every check this repo has: ShellCheck over the shell scripts, then each
# tests/*-test.sh suite under /bin/bash (3.2), the bash a fresh Mac runs
# setup.sh with. Run it before committing; there is deliberately no CI.
# Exits non-zero if any check fails, after running all of them.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failed=0

pass() { echo "✅ $1"; }
fail() { echo "❌ $1"; failed=$((failed + 1)); }

# Indent captured output under its check's line
indent() { printf '%s\n' "$1" | sed 's/^/   /'; }

# ShellCheck comes from the Brewfile, unpinned: a new release that adds a
# check should turn this red, which is how it finds new bugs.
if ! command -v shellcheck >/dev/null 2>&1; then
  fail "shellcheck not installed. Run: brew bundle --file=$repo/Brewfile"
elif shellcheck_output="$(shellcheck "$repo/setup.sh" "$repo"/scripts/*.sh "$repo"/tests/*.sh 2>&1)"; then
  pass "shellcheck (setup.sh, scripts/, tests/)"
else
  fail "shellcheck (setup.sh, scripts/, tests/)"
  indent "$shellcheck_output"
fi

# Put /bin/bash first on PATH so `#!/usr/bin/env bash`, in the suites and in
# the scripts they call, resolves to 3.2 rather than a newer Homebrew bash.
bash32_dir="$(mktemp -d)"
trap 'rm -rf "$bash32_dir"' EXIT
ln -s /bin/bash "$bash32_dir/bash"

for suite in "$repo"/tests/*-test.sh; do
  name="tests/$(basename "$suite")"
  if suite_output="$(PATH="$bash32_dir:$PATH" /bin/bash "$suite" 2>&1)"; then
    pass "$name (${suite_output##*$'\n'})"
  else
    fail "$name"
    indent "$(printf '%s\n' "$suite_output" | tail -n 20)"
  fi
done

echo ""
if [ "$failed" -eq 0 ]; then
  echo "✅ All checks passed."
else
  echo "❌ $failed check(s) failed."
  exit 1
fi
