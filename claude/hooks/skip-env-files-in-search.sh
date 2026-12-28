#!/usr/bin/env bash

# Make Claude's searches skip .env files, so they can't print secrets.
# Claude Code runs this when a session starts, then runs the lines it saves
# before every Bash command. "Hooks" in claude/README.md has the details.
set -euo pipefail

hooks_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# These lines run in zsh. Claude Code's own `grep` is a function that also
# searches hidden files, so wrap it, once, if it's there.
cat >> "$CLAUDE_ENV_FILE" <<EOF_LINES
export RIPGREP_CONFIG_PATH="$hooks_directory/skip-env-files.ripgreprc"
if (( \$+functions[grep] && ! \$+functions[_claude_grep] )); then
  functions -c grep _claude_grep
  grep() { _claude_grep --exclude='.env*' --exclude='!.env.example' "\$@"; }
fi
EOF_LINES
