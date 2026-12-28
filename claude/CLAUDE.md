## Bash paths

Bash already runs in the session working directory: pass every file and directory argument as an absolute path instead of prefixing a `cd`. Outside auto mode, a relative path after a `cd` prompts for approval. Search subtrees such as `apps`, `packages`, or `.github`, never the repo root: the Read deny rules in settings.json stop Read and `cat` on a `.env` file, but a recursive grep over the directory that holds it still prints matching lines from it. Explore and Plan subagents never load this file, so restate both rules in the prompt of any subagent that will run shell searches.

## Working agreements

- After a grill, "agree" settles the plan but starts nothing, tickets and replies included. Post the whole plan, end with "Type `/implement` to start", and wait for it. A grill inside another skill, such as `/triage` or `/wayfinder`, continues with that skill's own steps.
- When I ask for fixes on my open PR (`/simplify`, review findings, a bot's comment), commit and push them once the checks pass. Then say CI is running again and to wait before merging. If pushing would go against something we agreed, ask first and name the conflict.
- Before you recommend how to use a library, framework or UI component, check its docs for the version we use. Link the page, and say when the docs recommend something different from what we do, or don't cover it.
