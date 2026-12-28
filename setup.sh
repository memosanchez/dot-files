#!/usr/bin/env bash

# set -e: Exit immediately if a command exits with non-zero status
# set -u: Treat unset variables as an error
# set -o pipefail: Return value of a pipeline is the value of the last command to exit with non-zero status
set -euo pipefail

# Store the current directory and script directory
current_directory="$(pwd)"

# dirname: Extracts the directory part of a pathname
# BASH_SOURCE[0]: Array containing source filename of the current script
# Resolved to an absolute path so references still work after the cd below,
# no matter where the script was invoked from.
script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Sync manifest: one "<repo-dir>:<destination>" entry per synced directory.
# The sync loop, the backup layout, and --restore all derive from this list,
# so it is the single place to add or remove a synced directory. The repo dir
# name doubles as the backup subfolder name.
sync_manifest=(
  "shell:$HOME"
  "git:$HOME"
  "claude:$HOME/.claude"
  "mise:$HOME/.config/mise"
)

backup_root="$HOME/.dotfiles-backup"

# Copy one directory into place, backing up anything overwritten.
# Backups mirror the destination: a file replaced under <destination> lands
# under $backup_directory/<backup_name> at the same relative path, which is
# exactly the layout restore_backup plays back.
#
# rsync flags:
# -a: Archive mode (recursive, preserves symlinks, times, group, owner)
# -v -q: Verbose but quiet (errors only)
# --no-perms: Don't preserve permissions (let the local umask decide)
# --backup / --backup-dir: Keep copies of files that would be overwritten
# Note: no --delete — removing a file from the repo never removes it from
# the destination.
sync_dir() {
  local source="$1" destination="$2" backup_name="$3"
  shift 3
  rsync -avq --no-perms --backup --backup-dir="$backup_directory/$backup_name" "$@" \
    "$source" "$destination" \
    || { echo "❌ ${source} sync failed. Check permissions?"; exit 1; }
}

# Play a backup set back over its destinations. Walks the same manifest as
# the sync loop: each entry restores $backup/<repo-dir>/ onto <destination>.
# Skills backups nest under claude/skills, so the claude entry covers them.
# Only files a sync overwrote are in a backup set; files a sync newly created
# are not, so a restore does not remove those. The restore itself backs up
# whatever it overwrites, so a restore can be undone the same way.
restore_backup() {
  local timestamp="${1:-}"
  local backup entry name destination listed covered dir restored=0
  local restore_backup_directory

  if [ -z "$timestamp" ]; then
    echo "Usage: ./setup.sh --restore <timestamp>"
    echo ""
    echo "Available backups:"
    listed=""
    if [ -d "$backup_root" ]; then
      for dir in "$backup_root"/*/; do
        [ -d "$dir" ] || continue
        # Empty sets (from runs that overwrote nothing) are not restorable
        if [ -n "$(find "$dir" \( -type f -o -type l \) 2>/dev/null | head -1)" ]; then
          echo "   $(basename "$dir")"
          listed=1
        fi
      done
    fi
    [ -n "$listed" ] || echo "   (none)"
    exit 0
  fi

  backup="$backup_root/$timestamp"
  if [ ! -d "$backup" ]; then
    echo "❌ No backup found at $backup"
    echo "   Run ./setup.sh --restore to list available backups."
    exit 1
  fi

  restore_backup_directory="$backup_root/$(date +%Y%m%d-%H%M%S)"
  for entry in "${sync_manifest[@]}"; do
    name="${entry%%:*}"
    destination="${entry#*:}"
    [ -d "$backup/$name" ] || continue
    echo "♻️  Restoring $name → $destination"
    rsync -avq --no-perms --backup --backup-dir="$restore_backup_directory/$name" \
      "$backup/$name/" "$destination" \
      || { echo "❌ Restore of $name failed. Check permissions?"; exit 1; }
    restored=$((restored + 1))
  done

  # Flag backup folders the current manifest no longer knows how to place
  for dir in "$backup"/*/; do
    [ -d "$dir" ] || continue
    covered=""
    for entry in "${sync_manifest[@]}"; do
      [ "$(basename "$dir")" = "${entry%%:*}" ] && covered=1
    done
    [ -n "$covered" ] || echo "⚠️  Skipped $(basename "$dir")/ — not in the current sync manifest."
  done

  if [ "$restored" -eq 0 ]; then
    echo "❌ Nothing restored: $backup has no folders matching the sync manifest."
    exit 1
  fi
  echo "✅ Restored backup $timestamp."
  if [ -n "$(find "$restore_backup_directory" \( -type f -o -type l \) 2>/dev/null | head -1)" ]; then
    echo "💾 Pre-restore state backed up to: $restore_backup_directory"
    echo "   To undo: ./setup.sh --restore $(basename "$restore_backup_directory")"
  else
    find "$restore_backup_directory" -type d -empty -delete 2>/dev/null || true
  fi
}

# Flatten skills: <name>/skills/<category>/<skill>/ → <destination>/skills/<skill>/
# Skills are organized into category folders in the repo, but Claude Code only
# discovers them one level deep — categories exist purely for repo organization.
# Destination and backup name derive from the manifest entry, so the manifest
# stays the single place that knows where claude/ lands.
sync_skills() {
  local name="$1" destination="$2"
  local loose_skills duplicates category_dir live_skill_dir skill_name
  [ -d "$name/skills" ] || return 0

  # Bail if any SKILL.md is sitting flat (not inside a category folder)
  loose_skills="$(find "$name/skills" -mindepth 2 -maxdepth 2 -name SKILL.md 2>/dev/null)"
  if [ -n "$loose_skills" ]; then
    echo "❌ Found SKILL.md files outside a category folder:"
    # sed prefixes every line of a multi-line variable; ${var//} can't anchor
    # shellcheck disable=SC2001
    echo "$loose_skills" | sed 's/^/   /'
    echo "   Move each into $name/skills/<category>/<skill-name>/SKILL.md"
    exit 1
  fi

  # Bail if two categories define the same skill name (would silently clobber)
  # Skill directory names are repo-controlled, safe for xargs
  # shellcheck disable=SC2038
  duplicates="$(find "$name/skills" -mindepth 2 -maxdepth 2 -type d 2>/dev/null | xargs -n1 basename 2>/dev/null | sort | uniq -d)"
  if [ -n "$duplicates" ]; then
    echo "❌ Duplicate skill names across categories:"
    # shellcheck disable=SC2001
    echo "$duplicates" | sed 's/^/   - /'
    echo "   Each skill name must be unique across all category folders."
    exit 1
  fi

  mkdir -p "$destination/skills"
  for category_dir in "$name"/skills/*/; do
    [ -d "$category_dir" ] || continue
    sync_dir "$category_dir" "$destination/skills/" "$name/skills"
  done

  # Warn about live skills the repo doesn't know about. Sync never deletes,
  # so renaming a skill in the repo leaves the old copy behind in
  # <destination>/skills — and that stale copy stays model-invocable.
  # Only folders holding a SKILL.md are skills; Claude Code keeps its own
  # account-synced skills in a synced/ container here, which isn't stale.
  for live_skill_dir in "$destination"/skills/*/; do
    [ -f "${live_skill_dir}SKILL.md" ] || continue
    skill_name="$(basename "$live_skill_dir")"
    if [ -z "$(find "$name/skills" -mindepth 2 -maxdepth 2 -type d -name "$skill_name")" ]; then
      echo "⚠️  $destination/skills/$skill_name is not in this repo (stale rename or external skill) — consider deleting it"
    fi
  done
}

# --restore replays a previous backup instead of running setup
if [ "${1:-}" = "--restore" ]; then
  restore_backup "${2:-}"
  exit 0
fi

# Refuse anything else rather than silently running a full sync
if [ "$#" -gt 0 ]; then
  echo "❌ Unknown argument: $1"
  echo "   Usage: ./setup.sh [--restore [timestamp]]"
  exit 64
fi

# Check if script directory exists and perform git pull
if [ -d "$script_directory" ]; then
  cd "$script_directory" || { echo "❌ Oops! Couldn't access the script directory."; exit 1; }

  # Check for uncommitted changes
  if [ -n "$(git status --porcelain)" ]; then
    echo "⚠️  Warning: You have uncommitted changes in this repository."
    read -p "   Continue anyway? (y/N) " -n 1 -r
    echo # Move to a new line
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
      echo "❌ Setup cancelled. Please commit or stash your changes first."
      exit 1
    fi
  fi

  echo "🔄 Fetching the latest updates from the repository..."
  version_before_pull="$(git rev-parse HEAD:setup.sh)"
  git pull origin main --quiet || { echo "❌ Git pull failed. Are you connected to the internet?"; exit 1; }

  # bash keeps running the copy of this file it opened, even after the pull
  # replaces it, so hand over to the new one. Done before the backup directory
  # exists because exec skips the EXIT trap that sweeps it.
  if [ "$(git rev-parse HEAD:setup.sh)" != "$version_before_pull" ]; then
    echo "🔄 setup.sh was updated. Starting again with the new version..."
    exec "$script_directory/setup.sh"
  fi
fi

# Create timestamped backup directory
backup_directory="$backup_root/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup_directory"
echo "📦 Creating backup at: $backup_directory"

# Sweep empty backup dirs on any exit (including interrupted or failed runs)
# so --restore only ever lists sets that contain something
trap 'find "$backup_directory" -type d -empty -delete 2>/dev/null || true' EXIT

# Install Homebrew and packages
## Check if Homebrew is installed, install if missing
if ! command -v brew &>/dev/null; then
  echo "🍺 Homebrew not found. Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || {
    echo "❌ Homebrew installation failed. Check your internet connection and try again."
    exit 1
  }
  # Make brew available in the current shell session
  eval "$(/opt/homebrew/bin/brew shellenv)"
  echo "✅ Homebrew installed successfully."
fi

## Install packages from Brewfile
# One failed package (often one Homebrew renamed or removed) shouldn't block
# the config sync, so warn and keep going.
if command -v brew &>/dev/null; then
  echo "🍺 Installing Homebrew packages from Brewfile..."
  brew bundle --file="${script_directory}/Brewfile" \
    || echo "⚠️  brew bundle failed. Check \`brew doctor\`, then rerun \`brew bundle --file=${script_directory}/Brewfile\`."
else
  echo "⚠️  Homebrew is not available. Skipping package installation."
  echo "   Install manually: https://brew.sh"
fi

## Install NumPy into gcloud's virtualenv
# NumPy speeds up IAP tunnels, and the gcloud cask rebuilds this virtualenv
# on every upgrade, so it has to go back in after brew bundle.
gcloud_pip="$HOME/.config/gcloud/virtenv/bin/pip3"
if [ -x "$gcloud_pip" ]; then
  echo "☁️  Installing NumPy into gcloud's virtualenv..."
  "$gcloud_pip" install --quiet --disable-pip-version-check numpy \
    || echo "⚠️  NumPy install failed. Rerun \`${gcloud_pip} install numpy\` once you're back online."
fi

# Sync every directory in the manifest to its destination
for entry in "${sync_manifest[@]}"; do
  name="${entry%%:*}"
  destination="${entry#*:}"
  case "$name" in
    shell)  echo "🐚 Copying shell configuration files to home directory..." ;;
    git)    echo "🔧 Setting up git configuration files..." ;;
    claude) echo "🤖 Setting up Claude configuration..." ;;
    *)      echo "📁 Syncing ${name}/ → ${destination}..." ;;
  esac
  mkdir -p "$destination" || { echo "❌ Failed to create ${destination}. Check permissions?"; exit 1; }
  if [ "$name" = "claude" ]; then
    # skills/ needs a flattening pass (category folders stripped), so it is
    # excluded here and handled by sync_skills right after.
    sync_dir "$name/" "$destination" "$name" --exclude='skills'
    "$script_directory/scripts/keep-machine-settings.sh" \
      "$backup_directory/$name/settings.json" "$destination/settings.json"
    sync_skills "$name" "$destination"
  else
    sync_dir "$name/" "$destination" "$name"
  fi
done

# `rex skill setup` installs Rex's skill and SessionStart hook, or updates them
# to match the installed Rex. It is idempotent, so it runs every time.
# --session-naming is explicit because a first install defaults it to off, and
# every new machine is one. --agent claude: without it, setup
# also wires in any other agent it finds on the machine.
# `rex` is on PATH via the Brewfile cask or inside a Rex pane; a DMG install
# outside Rex only has the copy inside the app bundle.
rex_bin="$(command -v rex || true)"
rex_bundled="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
if [ -z "$rex_bin" ] && [ -x "$rex_bundled" ]; then
  rex_bin="$rex_bundled"
fi
if [ -n "$rex_bin" ]; then
  echo "🦖 Setting up Rex's agent skill and hook..."
  "$rex_bin" skill setup --agent claude --session-naming \
    || echo "⚠️  rex skill setup failed. Rerun \`rex skill setup\` from a Rex pane."
else
  echo "⚠️  Rex not found; skipping its agent setup. Is the Brewfile installed?"
fi

# Install what the just-synced mise config lists (node, terraform, global npm
# CLIs). A failed download is transient and leaves synced config intact, so
# warn and keep going rather than skip the signing setup below.
if command -v mise &>/dev/null; then
  echo "🧰 Installing mise tools..."
  mise install || echo "⚠️  mise install failed. Rerun \`mise install\` once you're back online."
else
  echo "⚠️  mise not found; skipping tool install. Is the Brewfile installed?"
fi

echo "🔏 Configuring local commit-signature verification..."
# Everything signing-related is machine-local: signing keys differ per
# machine, so none of it is tracked in this repo. The script exits 0 without
# failing setup when signing is not configured on this machine yet.
# Background: README.md "Commit Signature Verification"
# The colon-separated list mirrors git's --global scope: ~/.gitconfig plus
# the XDG global config, with the first file that defines a key winning.
# Every ~/.gitconfig-* on this machine is a work identity; when there are none,
# the unmatched pattern is skipped like any other missing file.
"${script_directory}/scripts/configure-signing.sh" \
  "$HOME/.gitconfig:${XDG_CONFIG_HOME:-$HOME/.config}/git/config" \
  "$HOME/.gitconfig.local" \
  "${XDG_CONFIG_HOME:-$HOME/.config}/git/allowed_signers" \
  "$HOME"/.gitconfig-*

# Return to the original directory
cd "$current_directory" || { echo "❌ Couldn't return to where you started."; exit 1; }

# Report the backup when it holds anything (files or replaced symlinks);
# otherwise the EXIT trap sweeps the empty dirs away
if [ -n "$(find "$backup_directory" \( -type f -o -type l \) 2>/dev/null | head -1)" ]; then
  echo "💾 Backed up existing files to: $backup_directory"
  echo "   To restore: ./setup.sh --restore $(basename "$backup_directory")"
fi

echo "✅ Done."
