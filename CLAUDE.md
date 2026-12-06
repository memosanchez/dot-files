# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

- `./setup.sh` - bring this machine in line with the repo: pull, install
  Homebrew packages and mise tools, sync the sync manifest into place
  (overwritten files go to a backup set), configure commit signing.
  The script is the source of truth for the steps and their order.
- `./setup.sh --restore [timestamp]` - restore a backup set (no timestamp
  lists them)
- `scripts/check.sh` - run before committing

## Architecture

This is a dotfiles management repository that:
1. Uses rsync with per-run backups for file synchronization (permissions are
   left to the local umask via `--no-perms`)
2. Drives the sync from a manifest in setup.sh: one "<repo-dir>:<destination>"
   entry per synced directory; the sync loop, backup layout, and --restore all
   derive from it
3. Keeps `Brewfile` out of the sync manifest - it is only consumed by
   setup.sh, never copied to $HOME
4. Passes every path into `scripts/configure-signing.sh` as an explicit
   argument so the script can be tested against fixtures

The setup process is idempotent - running it multiple times is safe and will
update configurations to the latest version. Sync never deletes: removing a
file from the repo leaves the copy already in $HOME in place.

See `GLOSSARY.md` for the domain glossary and `docs/adr/` for recorded
decisions (notably: no sandbox seam in setup.sh - backups are the safety net).

## Coding Conventions

- Include emoji indicators in console output (🔄, 🐚, 🔧, ✅, ❌)
- Use rsync with `-avq --no-perms` flags for file copying
- Maintain original context (return to starting directory)
