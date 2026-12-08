# PR mode report

The `--for pr` output: a report for the user to decide what to post. Outside the table and the comment drafts, aim for about 300 words, and expand any finding only when the user asks.

## Shape

1. First line: `Mode: pr`, then the PR.
2. One table, one row per finding from every source, rejected ones included:

   | # | Source | Finding | Action | Evidence | Reviewer, you | Reason |
   |---|---|---|---|---|---|---|

   - **Finding**: ten words or fewer.
   - **Action**: for a rejection, `Reject` plus its reason code. For a Skip, its tag. For a restatement, `same as #n`.
   - **Reviewer, you**: the reviewer's grade verbatim, then yours, for example `important, low`.
   - **Reason**: one line, citing `path:line`, a commit, or a docs link.
3. **Overall call**: approve, approve with comments, or request changes, with one line on why. Name any open spec debate in the thread here.
4. **Comment drafts**: for the top one or two findings, ranked by action (Blocker, Post, Ask), then severity, then likelihood, then number. Ask counts only when nothing ranks higher. When no finding reaches Ask, say there is nothing to post. Every other finding stays in the table.
5. **Suggestions**: up to about three Post (suggestion) findings, each a one-line comment plus its `suggestion` block, outside the one-or-two cap.

## Comment drafts

Write each draft as a peer offering a careful read:

- One to three sentences, one comment per root cause.
- Plain words that a reader outside the team follows.
- A statement for Blocker and Post. A direct question for Ask.
- Periods, commas, question marks, quotation marks and backticks only.
- The concrete consequence for a real user or caller, rather than the rule that names it.
- References to the code, the PR, and public docs links only, so tickets, ADRs and `REVIEW.md` stay out of the comment.
- What you observed, in a person's voice ("seems to", "doesn't seem to match, for example"), rather than as a probe or run report.
- A question about the underlying gap when the only fix you have would patch a symptom.
- How often something happens only when you have evidence for it. Otherwise ask.
- Confidence pitched at what the user can defend. What you ran reads as fact. What you only read reads as a question.
- A one-click `suggestion` block when the fix is a contiguous range in the diff and you have run it.
