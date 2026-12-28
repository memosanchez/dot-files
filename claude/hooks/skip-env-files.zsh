# Make Claude's searches skip .env files, so they can't print secrets. A hook in
# settings.json saves these lines when a session starts, and Claude Code runs
# them before every Bash command. "Hooks" in claude/README.md has the details.
export RIPGREP_CONFIG_PATH="$HOME/.claude/hooks/skip-env-files.ripgreprc"

# Claude Code's own `grep` is a function that calls ugrep and includes hidden
# files. Wrap it only while it does: the wrapper doesn't mention ugrep, so a
# second run leaves it alone too.
if [[ "$functions[grep]" == *ugrep* ]]; then
  functions -c grep _claude_grep
  grep() {
    _claude_grep --exclude=.env --exclude='.env[!.]*' --exclude=.env.e \
      --exclude='.env.[!e]*' --exclude='.env.e[!x]*' "$@"
  }
fi
