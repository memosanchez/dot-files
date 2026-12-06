# setup.sh stays a shell script rather than a dotfiles manager

Reviewed 2026-12-05, before building `scripts/check.sh` around the shell
code: we keep setup as Bash. Only shell runs on a fresh Mac (`/bin/bash`
3.2, `/bin/zsh`; `python3` and `git` are Command Line Tools stubs until
those are installed), and Homebrew's own installer needs bash, so some
shell bootstrap stays whatever else we adopt. No dotfiles manager met
the rest of what setup does: copy rather than link, never delete, keep a
backup set per run with restore, flatten skill categories, and keep
`~/.claude/settings.json` a plain file Claude Code can write to without its
writes landing in the repo.

## Considered Options

- **GNU Stow, dotbot, yadm, home-manager**: they link or track files in
  place, so Claude Code's writes (a `/model` choice) would land in the repo
  working tree, or, with home-manager's read-only store, fail.
- **chezmoi**: copies, and can manage part of a JSON file, but has no
  backup set and can't flatten skill categories without a script.
- **mise `[dotfiles]`** (new in 2026.6): copies, flattens categories with
  duplicate checks, and can own only some keys of `settings.json`. Revisit
  it once it has settled; it still has no backup set and needs a shell
  bootstrap to install mise itself.
