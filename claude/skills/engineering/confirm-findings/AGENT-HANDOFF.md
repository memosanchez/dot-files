# Agent mode fix list

The `--for agent` output: instructions for the agent that wrote the code. State each problem plainly and directly, as a fix to make.

## Handoff file

Save the fix list to `~/brillian/handoffs/<repo>-pr<N>-fixes.md`, or `<repo>-<branch>-fixes.md` when there is no PR, and print it in the reply. Send it to a running agent only when the user names that agent, after the user has seen it.

## Shape

```markdown
# Fix list: <repo> PR <N>, pass <P>

Ticket ids, ADR paths and these notes are context for you only. Leave them out of code comments, commits and the PR.

## Fix

1. `path:line` (Blocker | Post | Post (suggestion) | Skip)
   - Problem: what is wrong, in one or two sentences.
   - Fix: the change to make.
   - Proof: the test to add or run that fails before the fix and passes after.
   - Verify: the exact command.

## Check with the user before changing

- `path:line`: the Ask finding, and the question the user has to answer.

## Not changing

- #<n> (<source>): reason code, one line.
```

The Fix list holds every Blocker, Post, Post (suggestion) and Skip. Every rejected finding gets one line under Not changing, so each reviewer's findings stay visible. Ticket and ADR references are welcome here.

## Re-runs

When a handoff file for this work exists:

1. Run each item's Verify command and mark the item `fixed`, `not fixed`, or `regressed`, with the command's result as evidence.
2. Grade only findings that the file does not already hold.
3. Write a new pass section above the previous one, carrying forward every item marked `not fixed` or `regressed`.

PR mode grades from scratch on every run.
