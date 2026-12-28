# dot-files

Personal dotfiles: one repo that installs a consistent shell, git, and Claude
Code environment onto each machine.

## Language

**Sync manifest**:
The list in `setup.sh` of repo directories and their destinations
(`shell → $HOME`). The sync loop, the backup layout, and restore all derive
from it.
_Avoid_: dir list, config map

**Backup set**:
One timestamped directory under `~/.dotfiles-backup` holding every file a
single setup run overwrote, mirroring the destinations in the sync manifest.
_Avoid_: snapshot

**Restore**:
Playing a backup set back over its destinations
(`./setup.sh --restore <timestamp>`). Undoes what a sync overwrote — files a
sync newly created stay in place. A restore backs up whatever it overwrites,
so it can itself be undone.

**Skill flattening**:
The sync step that strips category folders from
`claude/skills/<category>/<skill>/` so skills land flat at
`~/.claude/skills/<skill>/`, the only layout Claude Code discovers.
_Avoid_: skills copy

**Machine-local**:
Config that lives only on one machine and is never tracked in the repo
(`~/.gitconfig.local`, `~/.zshrc.local`, `allowed_signers`,
`~/.config/mise/config.toml`). Setup may write
to it, but its contents never flow back into tracked files.
_Avoid_: local override (ambiguous with `settings.local.json`)

**Work identity**:
A per-employer git config file (e.g. `~/.gitconfig-work`) carrying its own
`user.email` and optionally its own signing key. Listed before the machine
identity in `allowed_signers` so `git verify-commit` displays it.

**Vendored skill**:
A skill copied from mattpocock/skills into `claude/skills/` as editable files
this repo owns. Local edits are expected and survive upstream syncs.
Rename-forks that still take upstream syncs (`two-axis-review`, from
upstream's `code-review`) are vendored too. Skills that take no upstream
syncs are simply ours: `standup`, `confirm-findings`, and `pr`, which replaces
the upstream skill of the same name.
_Avoid_: plugin skill, third-party skill

**External skill**:
A skill installed in `~/.claude/skills` that this repo deliberately does not
own, such as one installed from another author's repo. Neither a vendored
skill nor the stale copy a skill rename leaves behind.
_Avoid_: third-party skill, plugin skill

**Local edit**:
A deliberate change this repo carries on top of a vendored skill's upstream
text, such as the `setup-skills` rename or Linear tracker support.
_Avoid_: bump, customization, tweak

**Upstream sync**:
The periodic merge that brings vendored skills up to the latest
mattpocock/skills release while re-applying our local edits. See
`docs/adr/0002` for why we vendor instead of subscribing to the plugin.
_Avoid_: update, bump

**mise tool**:
A runtime or CLI whose version matters per directory (node, terraform) or that
must survive switching runtimes (global npm CLIs). Shared ones are declared in
`mise/conf.d/dotfiles.toml`.
_Avoid_: global npm package (those live inside one Node version)

**Brewfile package**:
A machine-wide tool with one unversioned install, always Homebrew's current
release (`gh`, `jq`, `gcloud`). Anything a repo pins belongs in mise instead.
_Avoid_: dependency

**Gone branch**:
A local branch whose upstream branch was deleted on the remote, usually
because its PR merged or closed. `git gone` decides which of these to delete.
_Avoid_: stale branch, dead branch

**Covered by a merged PR**:
A gone branch whose local tip is already contained in the head of a merged
PR for that branch, so deleting it loses no work. That includes a PR head that
GitHub's "Update branch" moved past the local tip. The only condition under
which `git gone` deletes a branch.
_Avoid_: merged (suggests `git branch -d`, which squash and merge-commit PRs
defeat)

## Example dialogue

> **Dev:** Where do I add a new synced directory?
> **Maintainer:** One entry in the sync manifest. The backup set and restore
> pick it up from there, nothing else to touch.
> **Dev:** And if setup overwrote something I hand-edited on this machine?
> **Maintainer:** It's in the latest backup set. `./setup.sh --restore` lists
> them, then pass the timestamp you want. Machine-local files are safer still.
> Setup appends missing lines to allowed_signers and re-points
> gpg.ssh.allowedSignersFile each run, and leaves the rest alone.
