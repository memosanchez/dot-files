# Coding standards

The rules a change to this repo is reviewed against. `scripts/check.sh`
enforces what a script can check; these rules need a reviewer's judgement.

## Shell scripts (`setup.sh`, `scripts/`)

- **Emoji status lines.** Every line a script prints for the user leads with
  an emoji: one per step (`📦`, `🔄`, `🍺`, `🐚`, `🔧`, `🧰`, `🔏`), `✅` for
  success, `⚠️` for a warning the run continues past, `❌` for a failure that
  stops it.
- **`rsync -avq --no-perms`.** Copy files with these flags, so permissions
  follow the local umask instead of the repo's file modes.
- **Return to the starting directory.** A script that changes directory goes
  back to where it was started before it finishes.

## Claude configuration (`claude/`)

- **Settings and their docs change together.** A change to
  `claude/settings.json` updates the section of `claude/README.md` that
  documents it, in the same commit. `tests/settings-test.sh` checks the
  plugin list and the status-line colours; every other section is the
  reviewer's to check.
