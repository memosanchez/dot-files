# Claude Code Configuration

This directory contains Claude Code configuration files that are synced to `~/.claude/` by the `setup.sh` script.

**Created:** 2025-10-01
**Last Modified:** 2026-10-05

## Files

### `CLAUDE.md`
User's private global instructions for all projects: Bash path rules and working agreements.

This file is copied to `~/.claude/CLAUDE.md` and applies to all Claude Code sessions.

### `settings.json`
Global user-level settings for Claude Code. Includes:

#### Machine-local settings
Claude Code saves some choices into `~/.claude/settings.json` itself: the `/model` and `/effort` picks, and what `/auto-mode-setup` records. `setup.sh` keeps any setting that only the live file has, and this file wins on every setting it contains, lists included. So deleting a setting here doesn't delete it from a machine that already has it.

There is no `effortLevel` here on purpose. In user settings, Claude Code ignores that key for Opus 5.5, Sonnet 5.5, Haiku 5.5, Fable 5.2 and newer. Set the level with `/effort`, which saves it per model under `modelSettings`. See https://code.claude.com/docs/en/settings-reference#effortlevel.

#### Auto Updates
`autoUpdatesChannel` is set to `"latest"` to track the newest release channel. Switch to `"stable"` (~1 week behind) if surprise regressions become a problem. There is no documented `autoUpdates: false` toggle — `autoUpdatesChannel` is the only update control.

#### MCP Servers
`enableAllProjectMcpServers` is set to `false` explicitly. This blocks any project's `.mcp.json` from auto-activating MCP servers without manual approval. Pair with `enabledMcpjsonServers` / `disabledMcpjsonServers` arrays for fine-grained control.

#### Permissions
- **defaultMode**: `"auto"` — lets Claude Code accept low-risk tool calls automatically while still prompting for riskier commands. Valid values: `"default"`, `"acceptEdits"`, `"plan"`, `"auto"`, `"dontAsk"`, `"bypassPermissions"`.

- **additionalDirectories**: `["~/.claude/"]` — lets Claude read your memory, plans, transcripts, and shell snapshots cross-session without per-prompt approval.

- **allow**: Commands that Claude can execute without asking for approval
  - Package manager commands (npm, pnpm, yarn lint/test/build/typecheck)
  - GitHub CLI read commands (pr, issue, repo, run operations, `gh api`)
  - Read-only git commands (status, log, diff, show, branch, remote, tag -l, stash list, fetch, ls-files, rev-parse)
  - Read-only Homebrew commands (list, info, search, config, doctor)
  - Read-only `mise` commands (current, ls, which)
  - Shell utilities (ls, diff, wc, which, jq, rg)
  - Version checks (python, node, npm)
  - Docker read operations (ps, images, logs)
  - WebFetch for documentation sites (Claude Code and Claude Platform docs, github, stackoverflow, MDN)

- **deny**: Dangerous commands that are explicitly blocked
  - Destructive file operations (`rm -rf`, `dd`, `mkfs`)
  - All `sudo` commands
  - Force git operations (`push --force`, `reset --hard`)
  - Destructive git operations (`checkout --`, `clean`)
  - Dangerous permission changes (`chmod -R 777`)
  - Opening or editing sensitive files (`.env`, `.pem`, `.key`, secrets, credentials, `.aws`, `.ssh`) in any project. `//**/` covers the whole computer; `**/` would cover only the project the session starts in

#### Hooks
`hooks/skip-env-files.zsh` makes Claude's `grep` and `rg` skip files whose names start with `.env`, except `.env.example` and other `.env.ex*` names. A `SessionStart` hook adds its lines to every session, subagents included. Without them, a search over a folder that holds a `.env` file prints its lines, because the `Read` deny rules don't stop that.

Claude isn't told that anything was skipped. `.env` files are still searched by `command grep`, by a `grep` that another command starts (`find -exec`, `xargs`, `timeout`, `bash -c`), by `rg -g` with a pattern that matches them, such as `'*'`, and by a script that opens the file itself.

The hook saves the lines to [`CLAUDE_ENV_FILE`](https://code.claude.com/docs/en/hooks#persist-environment-variables). They adjust the [`ugrep` that Claude's shell runs as `grep`](https://code.claude.com/docs/en/tools-reference#glob-tool-behavior). If an update switches to another tool, they leave `grep` alone, so that half stops working without a warning.

#### Plugins
Entries come from the `claude-plugins-official` marketplace unless noted.

Enabled:
- **context7** — fetch up-to-date library/framework documentation (OAuth)
- **frontend-design** — production-grade frontend component generation
- **linear** — Linear issue tracking and project management (OAuth)
- **playwright** — browser automation, testing, screenshots
- **diagram-design** — branded architecture, flowchart, sequence, and chart diagrams as HTML/SVG/PNG. From the `cathrynlavery/diagram-design` GitHub marketplace, registered under `extraKnownMarketplaces`

Explicitly disabled (kept in file for documentation):
- **commit-commands** — git commit/push/PR helpers; `/ship`, `/implement` and `git gone` cover them
- **vercel** — Vercel deploy / project management

#### Status Line
Custom status line displaying model name and context window usage:
- Model name with color coding: Sonnet (cyan), Opus (magenta), Haiku (green), Fable (blue)
- Context window usage percentage with color coding: green (< 60%), yellow (60-79%), red (80%+)

#### Environment Variables
The `env` object can be used to set environment variables for Claude Code sessions.

#### Attribution
`attribution.commit` and `attribution.pr` control commit/PR attribution templates. Both are empty strings here to suppress the `Co-Authored-By: Claude` trailer in commits and PR descriptions (the schema requires strings — `null` is rejected). The older `includeCoAuthoredBy` boolean is deprecated in current docs — use `attribution` instead.

`attribution.sessionUrl: false` stops Claude Code from appending the `https://claude.ai/code/session_...` link to commits and PR descriptions (default is `true`; a local session posted one to a PR on 2026-08-24, which is why this is pinned here). Caveat: these settings only cover sessions that read `~/.claude/settings.json` — local CLI and Remote Control (`/rc`) sessions. True cloud sessions started from claude.ai/code run on Anthropic infra and read only a `.claude/settings.json` committed inside the target repo, so commit the attribution block there if you ever start using them.

### Project-Specific Settings
You can create `.claude/settings.local.json` in any project directory to override global settings:

```json
{
  "env": {"PROJECT_VAR": "value"},
  "permissions": {
    "allow": ["Bash(make:*)"]
  }
}
```

Settings are merged with global settings (project settings take precedence). Add to `.gitignore` to avoid committing local preferences.

### `skills/`
User-authored skills, organized in the repo by category but **flattened on sync** to `~/.claude/skills/<skill>/SKILL.md`. Claude Code only discovers skills one level deep, so categories exist purely for repo organization — `setup.sh` strips the category folder when copying.

Repo layout:
```
skills/
├── general/
│   └── my-skill/SKILL.md
└── engineering/
    └── other-skill/SKILL.md
```

After `./setup.sh` runs:
```
~/.claude/skills/
├── my-skill/SKILL.md
└── other-skill/SKILL.md
```

**Rules enforced by setup.sh:**
- Every SKILL.md must live inside a category folder (no `skills/<skill>/SKILL.md` at the top level — setup will bail).
- Skill names must be unique across categories (no two categories can both define `grill-me` — setup will bail).

A skill is a packaged set of instructions Claude can invoke — automatically (when a request matches the skill's `description` frontmatter) or manually via `/<skill-name>` (unless `disable-model-invocation: true` is set). See https://code.claude.com/docs/en/skills for the full authoring guide.

**Minimum SKILL.md shape:**
```markdown
---
description: One-line summary Claude uses to decide when this skill applies. Be specific about triggers.
---

# my-skill

Instructions for Claude go here as plain Markdown.
```

Most skills here track [Matt Pocock's skills repo](https://github.com/mattpocock/skills) (last synced 2026-11-11, v1.3.2, plus backports of mattpocock/skills#1478 and #1532), with three local edits: the setup skill is de-branded to `setup-skills`, Linear is a first-class issue tracker option (`setup-skills/issue-tracker-linear.md`), and upstream's `code-review` is adopted as `two-axis-review` with narrowed triggers — its upstream name shadows Claude Code's built-in `/code-review` in the CLI (see mattpocock/skills#483). `confirm-findings`, `pr` and `standup` are original to this repo. Upstream's `ask-matt` router and its `misc/` and `in-progress/` buckets are deliberately skipped; see `docs/adr/0002` for the vendoring model.

Skills currently in this repo:

**general/**
- `grilling` — the shared interview discipline (model-invoked; the engine behind the grill-* skills)
- `grill-me` — run a `/grilling` session on a plan or design
- `handoff` — write a handoff document so a fresh agent can pick up the current conversation
- `setup-skills` — per-repo config the engineering skills read: issue tracker (Linear/GitHub/GitLab/local), triage labels, domain doc layout
- `standup` — copy-pasteable Slack standup from the previous working day's GitHub activity
- `teach` — multi-session teaching workspace (missions, lessons, learning records)
- `to-questionnaire` — turn a decision you can't answer alone into a questionnaire for someone else
- `wait-what` — re-pitch the last message when it didn't land
- `writing-for-agents` — reference for authoring predictable skills (with `SKILL-MECHANICS.md`)

**engineering/**
- `codebase-design` — shared deep-module vocabulary and principles (with `DEEPENING.md`, `DESIGN-IT-TWICE.md`)
- `confirm-findings` — re-grade a review's findings blind through six ordered checks, then report what to post (`--for pr`) or a fix list for the agent that wrote the code (`--for agent`) (with `COMMENT-STYLE.md`, `AGENT-HANDOFF.md`, `EXAMPLES.md`)
- `diagnosing-bugs` — disciplined diagnosis loop: feedback loop → reproduce + minimise → hypothesise → instrument → fix
- `domain-modeling` — build/sharpen the domain model; updates `GLOSSARY.md` and ADRs inline
- `grill-with-docs` — grilling session that also maintains the domain docs
- `implement` — implement a spec or tickets via `/tdd` at pre-agreed seams, one ticket per session
- `implement-spec` — implement a whole spec in one run: implementer subagents in their own worktrees work the ready tickets, merged onto one integration branch, then `/two-axis-review`
- `improve-codebase-architecture` — scan for deepening opportunities, present as an HTML report, grill through picks
- `pr` — write a PR title and body: a prose Summary readable in 30 seconds, then only the sections the change needs (model-invoked)
- `prototype` — throwaway prototype to answer a design question (single shareable HTML file or UI variants)
- `research` — investigate a question against primary sources, capture findings as a Markdown file in the repo
- `retro` — review a session and suggest changes to the agent's environment (checks, coding standards, CLAUDE.md)
- `tdd` — red → green loop with seams, anti-patterns, and loop rules
- `to-spec` — synthesize the conversation into a spec and publish to the configured tracker
- `to-tickets` — break a plan/spec into tracer-bullet tickets with native blocking edges
- `triage` — move issues (and external PRs) through a triage-role state machine
- `two-axis-review` — review a diff on two axes: Standards (repo standards + Fowler smells) and Spec (does it match the ticket?), in parallel sub-agents
- `wayfinder` — plan work too big for one session as a map of investigation tickets
- `wizard` — generate an interactive bash walkthrough for steps only a human can do (with `template.sh`)

To start a new skill, copy any of the above into the category folder that fits, then rename the directory and edit the frontmatter.

## Directory Structure

```
claude/
├── README.md         # This file
├── CLAUDE.md         # Global instructions for Claude Code
├── settings.json     # Global user settings
├── commands/         # Custom slash commands (add your own)
├── hooks/            # Files used by the hooks in settings.json
└── skills/           # User-authored skills, grouped by category
    ├── general/      # see "Skills currently in this repo" above
    └── engineering/
```

## Usage

### Installation
Run the main setup script from the repository root:
```bash
./setup.sh
```

This will:
1. Pull latest changes from the repository
2. Sync `claude/` directory to `~/.claude/`
3. Create backups of any existing files

### Customization

#### Adding New Permissions
Edit `settings.json` and add to the `allow` or `deny` arrays:
```json
{
  "permissions": {
    "allow": [
      "Bash(your-command:*)"
    ]
  }
}
```

#### Creating Project-Specific Settings
1. Create `.claude/settings.local.json` in your project directory
2. Add your custom settings (permissions, env vars, etc.)
3. Add to `.gitignore` to keep it local

#### Custom Slash Commands
Create markdown files in `claude/commands/` to add custom commands:
```bash
mkdir -p claude/commands
echo "Your custom command prompt here" > claude/commands/my-command.md
```

Then use with `/my-command` in Claude Code sessions.

## Best Practices

1. **Version Control**: Keep `CLAUDE.md` and `settings.json` in version control to share preferences across machines
2. **Local Settings**: Use `settings.local.json` for machine-specific or project-specific overrides
3. **Permission Management**: Regularly review and update permissions as your workflow evolves
4. **Documentation**: Update this README when adding new configuration patterns
5. **Security**: Be cautious with `allow` permissions - prefer explicit over broad patterns

## Troubleshooting

### Settings Not Taking Effect
- Ensure you ran `./setup.sh` after making changes
- Check that files are in `~/.claude/` (not just the repo)
- Restart Claude Code session

### Permission Denied Errors
- Add the command to the `allow` list in `settings.json`
- Check that the pattern matches (use `*` wildcards appropriately)
- Remember that `Bash()` wraps command names

### Status Line Not Showing
- Verify `jq` is installed: `which jq`
- Check the command syntax in `settings.json`
- Look for shell errors in terminal output

## References

- [Claude Code Documentation](https://code.claude.com/docs/en/overview)
- [Settings Reference](https://code.claude.com/docs/en/settings)
- [Skills and Custom Commands](https://code.claude.com/docs/en/skills)
