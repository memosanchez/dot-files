---
name: pr
description: "Use when writing or updating a PR's title or body."
---

Write for a reviewer who hasn't seen the work, with no preamble. Only the Summary has a word limit. In the other sections, state each fact once and leave out what the reviewer wouldn't use. Always keep risks and known side effects. Use the terms in the repo's `GLOSSARY.md` when it has one.

Keep sentences to about 25 words, with one idea each. Call each thing by the same name throughout, and break up strings of more than three nouns. In the Test plan, give one action per step.

## Title

Say what changes, in the repo's title style. Name each change when there are several. Ticket ids stay out of the title.

## Body

Use these sections in this order, each only when its condition holds.

### `## Summary`: always

Prose only, about 100 words at most, that a person can read once in 30 seconds. Say what was wrong or missing, then what's different now, in plain words. Lead with the effect on the people who use it, or on the people who work on the code when users won't notice. How the change works goes in Changes.

### `## Changes`: more than one change, or a reviewer needs to know how it works

One bullet per change: its name in bold, then what changed, how it works and why, in a sentence or two. No file lists: the diff has them.

Add a diagram when the words alone don't show the new shape. Use one at most, the smallest that works:

- the order things run in: a call tree
- UI structure: a component tree
- how parts talk to each other: a Mermaid diagram

### `## Before and after`: it looks different

Screenshots side by side in a two-column table, taken at the same place and window size.

### `## Risk`: reverting won't fully undo it, or it touches data, money or access

What breaks if this is wrong, who it affects, what limits that, and how to undo it. State facts the reviewer can check, and say so when you don't know how to undo it.

### `## Evidence`: behavior changes, or the change relies on how a library or SDK works

What you tried and what you saw. Show the same case before and after when you can, such as output that was wrong and is now right.

Link the library's or SDK's own docs when they back up a specific point in this PR, and say what each link shows. The repo's own docs don't count as evidence.

Linting, type checks, builds, commit hooks and "tests pass" never count as evidence, even in a repo without CI. A new test or lint rule earns a bullet when you ran it against the old code and saw it fail.

### `## Known limits`: a reviewer might assume it's covered, or it has a side effect

What this PR doesn't fix, the side effects you know of, and what you didn't check.

### `## Test plan`: something needs checking by hand

Only steps a person still has to perform, each with the result to expect. A check you already did by hand is evidence.

### Closing line

End with `Closes <ticket id>.` when merging should close a ticket.

## Example

> **Send each reminder email once**
>
> ## Summary
>
> Some customers got the same reminder two or three times. It happened when the nightly job failed partway and started again from the top of the list. A retry now emails only the customers who haven't had theirs.
>
> ## Changes
>
> - **Retry:** checks the send log first and picks up where the last run stopped.
>
> ## Evidence
>
> - Stopped the job after 5 of 10 reminders and let it retry. Before, the first 5 customers got two emails. Now all 10 get one.
>
> ## Known limits
>
> - Reminders sent by hand from the admin page aren't in the log, so the job can still repeat those.
