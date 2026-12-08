# Agent mode fix list

The `--for agent` output: instructions for the agent that wrote the code.

## Handoff file

Save the fix list to `~/brillian/handoffs/<repo>-pr<N>-fixes.md`, or `<repo>-<branch>-fixes.md` when there is no PR, and print it in the reply.

## Delivery

With `--to`, deliver one line after the user has seen the list: `Read the fix list at <path> and work through the Fix section. Check the Ask items with me first.`

1. **Resolve the target**, first match wins: a Rex session label (`rex ls --json`), a Claude agent name (ListAgents), then a description matched against both lists. Name the session it resolved to and wait for the user's yes.
2. **Rex session.** Find the pane running Claude, usually the active window's `focused_block_id` in `rex session inspect <session> --json`, and ask the user when unsure. Read it with `rex capture -b <block> --trim`. When it shows an idle Claude prompt, type the line with `rex send -b <block> '<line>'` and press `rex send-key -b <block> enter`. Otherwise stop and tell the user what the pane shows.
3. **Claude agent name.** Send the same line with SendMessage.
4. **`--to new`, or no match.** Offer to open a Rex tab in the repo with `rex run -c <repo> -- claude '<line>'`, and open it once the user confirms.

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
