# Agent mode fix list

The `--for agent` output: instructions for the agent that wrote the code.

## Handoff file

Save the fix list to `~/brillian/handoffs/<repo>-pr<N>-fixes.md`, or `<repo>-<branch>-fixes.md` when there is no PR, and print it in the reply.

## Delivery

`--to <target>` is the user's ask to deliver this line: `Read the fix list at <path> and work through the Fix section. Check the Ask items with me first.`

Read the Rex session labels and the Claude agent names (ListAgents) in parallel. Resolve the target in this order: a label, then an agent name, then a description matched against both. Name the resolved session, or a new tab in the repo for `new` and no match, and deliver once the user says yes.

- **Rex session.** Use the `rex` skill to find the session's focused pane and read its last 30 lines. Type the line and press Enter when it shows an idle Claude prompt. Otherwise stop and tell the user what the pane shows.
- **Claude agent.** SendMessage.
- **New tab.** Use the `rex` skill to open a tab in the repo running `claude '<line>'`.

## Shape

```markdown
Mode: agent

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

Ticket and ADR references are welcome here.

## Re-runs

When a handoff file for this work exists:

1. Run the Verify commands together where they share a test runner, then mark each item `fixed`, `not fixed`, or `regressed`, with the command's result as evidence.
2. Grade only findings that the file does not already hold.
3. Write a new pass section above the previous one, carrying forward every item marked `not fixed` or `regressed`.
