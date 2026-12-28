# Skills from mattpocock/skills are vendored as an editable fork

Since v1.2.0, mattpocock/skills ships as a read-only Claude Code marketplace
plugin that auto-updates. We stay on vendored copies in `claude/skills/`
instead (decided 2026-08-06): this repo carries purposeful local edits the
plugin cannot hold — Linear issue-tracker support (`issue-tracker-linear.md`
and its wiring in `setup-skills`), the `setup-matt-pocock-skills` →
`setup-skills` rename and de-branding (every pointer to it included), and
`two-axis-review`, a rename-fork of upstream's `code-review` with narrowed
triggers that avoids colliding with Claude Code's built-in command (every
caller re-pointed at it).
The cost is a manual upstream sync per release: a three-way merge against
the upstream version last synced from, re-applying the local edits above.
It stays manual on purpose: tooling written against upstream's layout would
break whenever upstream reorganizes, and it has (skills moved between
categories, the CONTEXT.md → GLOSSARY.md rename).
Blob-matching files against upstream git history separates local edits from
staleness. Codex metadata (`agents/` dirs) is stripped on vendoring; the
`ask-matt` router and the `misc/` and `in-progress/` buckets are
deliberately not vendored.

Upstream's `pr` is not vendored either (decided 2026-12-27). It opens the
body with a diagram, and we want a prose summary a person can read in 30
seconds, so `pr` here is our own skill under the same name. An upstream sync
leaves it alone. We tried this on 2026-10-06 and went back the same day to
keep upstream's visuals, Evidence and Merge Danger guidance; this version
keeps a shorter form of all three.
