#!/usr/bin/env bash

# Run every check this repo has; README.md's "Checks" section says what and why.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failed=0

pass() { echo "✅ $1"; }
fail() { echo "❌ $1"; failed=$((failed + 1)); }
indent() { sed 's/^/   /'; }

shellcheck_label="shellcheck (setup.sh, scripts/, tests/, claude/hooks/)"
if ! command -v shellcheck >/dev/null 2>&1; then
  fail "shellcheck not installed. Run: brew bundle --file=$repo/Brewfile"
elif shellcheck_output="$(shellcheck "$repo/setup.sh" "$repo"/scripts/*.sh "$repo"/tests/*.sh "$repo"/claude/hooks/*.sh 2>&1)"; then
  pass "$shellcheck_label"
else
  fail "$shellcheck_label"
  indent <<<"$shellcheck_output"
fi

# Put /bin/bash first on PATH so `#!/usr/bin/env bash`, in the suites and in
# the scripts they call, resolves to 3.2 rather than a newer Homebrew bash.
bash32_dir="$(mktemp -d)"
trap 'rm -rf "$bash32_dir"' EXIT
ln -s /bin/bash "$bash32_dir/bash"

for suite in "$repo"/tests/*-test.sh; do
  name="tests/$(basename "$suite")"
  if suite_output="$(PATH="$bash32_dir:$PATH" /bin/bash "$suite" 2>&1)"; then
    # Every suite ends by printing "N tests, M failure(s)"; show that line
    pass "$name (${suite_output##*$'\n'})"
  else
    fail "$name"
    tail -n 20 <<<"$suite_output" | indent
  fi
done

echo ""
if [ "$failed" -eq 0 ]; then
  echo "✅ All checks passed."
else
  echo "❌ $failed check(s) failed."
  exit 1
fi
