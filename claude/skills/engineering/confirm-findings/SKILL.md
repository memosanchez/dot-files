---
name: confirm-findings
description: Re-grade a prior review's findings blind, through six ordered checks, and report an action per finding, either for posting on a PR or as a fix list for the agent that wrote the code.
argument-hint: "[--for pr|agent] [PR url or number] [--to session|new, agent mode only]"
disable-model-invocation: true
---

# confirm-findings

Every prior finding is a hypothesis. Grade it yourself, from the code, the spec and the PR thread, before you see what the reviewer thought of it.

## Terms

| Term | Meaning |
|---|---|
| **Finding** | One claim, from one review, about the change. |
| **Source** | The review that produced it: two-axis standards, two-axis spec, code-review, a bot, or a human review the user hands you. |
| **Check** | One of the six ordered checks below. |
| **Reason code** | The check a rejected finding failed: `fixed`, `wrong`, `unreachable`, `not-from-pr`, `intended`, `not-a-standard`. |
| **Evidence** | How you verified it: `read`, `ran`, `docs`, `screenshot`. |
| **Action** | Your verdict on one finding: Blocker, Post, Post (suggestion), Ask, Skip, or Reject. |
| **Severity** | Impact times likelihood, one word (high, medium, low). Secondary to the action. Rejected findings carry none. |
| **Overall call** | Approve, approve with comments, or request changes. |
| **Mode** | `pr` (default) or `agent`, from `--for`. |
| **Fix list** | Agent mode's output, saved as a **handoff file**. |

Report in these words.

## Steps

Steps 1 to 4 are the same in both modes. Only step 5 differs. Name the mode on the report's first line.

### 1. Gather

- **Findings.** Number every finding from every review the user ran and from bot review comments on the PR. A finding that restates an earlier one keeps its number, is marked "same as #n", and is graded once with it. Done when each source's list is fully numbered.
- **Spec.** The ticket, the PR description, and the commit messages. When they conflict, the most recently updated one wins, and the report names the conflict.
- **Standards.** The same sources the two-axis review uses (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, `CLAUDE.md` or `AGENTS.md` when there is none), plus `REVIEW.md`.
- **Diff.** Write it to the scratchpad once.
- **Thread.** The full PR thread, resolved comments included. Human comments are context for the checks: a finding already raised and answered there is graded in that light.
- **Snapshot.** Pin every repo a grader reads to the commit under review, and read with `git show <sha>:<path>`. When a grader may need to run code, use the checkout if it already sits at that commit, or add one detached worktree for every grader to share (`git worktree add --detach <scratchpad>/wt <sha>`) and remove it when done.
- **Original grades.** Record each finding's severity and reasoning verbatim for step 4. Strip severity labels and verdict words from every finding and bot comment that graders will see.
- **Earlier runs.** Agent mode reads an existing handoff file for this work now (see [AGENT-HANDOFF.md](AGENT-HANDOFF.md)). PR mode grades from scratch every run.

### 2. Grade blind

Write one shared brief file in the scratchpad holding: the spec, the standards files, the paths of the diff and the worktree, this file's **Six checks** and **Actions** sections, and [EXAMPLES.md](EXAMPLES.md). Batch the findings: grouped by the first file they cite, findings citing no file in one batch, at most about eight per batch. Give each batch its findings restated as neutral sentences with `path:line`, plus the diff hunks and stripped thread comments for its files. Dispatch one fresh-context grader per batch, all in one message. Each grader reads the shared brief and its batch in full and returns, per finding, either the reason code and its evidence line, or the action, severity, evidence label and a one-line reason. Done when every numbered finding has a reason code or an action.

### 3. Second grader

Regrade every finding graded Blocker or Post with fresh graders, batched and dispatched the same way. Post (suggestion) skips this step, because its `ran` evidence already settles it. If the two disagree on the action, the finding becomes Ask and carries both reasons. Done when every Blocker and Post has a second grade.

### 4. Compare

Now reveal the original grades. Show the reviewer's grade, verbatim, beside yours, and where they differ, one line on why. Done when every graded finding shows both grades.

### 5. Report

- `--for pr`: follow [COMMENT-STYLE.md](COMMENT-STYLE.md).
- `--for agent`: follow [AGENT-HANDOFF.md](AGENT-HANDOFF.md).

Done when every numbered finding appears in the report.

Post comments, approve, request changes, resolve threads, or message another agent only when the user asks for that action in this conversation.

## Six checks

Run them in this order. The first one a finding fails rejects it, with its reason code and one line of evidence citing `path:line`, a commit, or a docs link. Grade the claim as stated: when part of it is wrong, grade the true part and name the dropped part in the reason. When a true fact carries a false implication, grade the implication. Evidence you add to a finding, such as a new trigger or path, goes through the same checks before you cite it.

1. **`fixed`**: the commit under review already resolves it.
2. **`wrong`**: the code does not do what the finding claims. Check library behaviour against the official docs and link them. A finding whose premise about the product is false is wrong too.
3. **`unreachable`**: no real input reaches the failure, because this system enforces a guarantee at its own boundary (a schema the producer validates, a type, a database constraint, server-side validation). Trace backward from the failure: what has to go wrong first, and what already succeeded earlier in the same request? An incidental blocker, such as frontend-only validation or no caller passing that input today, leaves the finding reachable. Grade it on likelihood instead.
4. **`not-from-pr`**: the base branch already has it, either on lines the PR leaves untouched or through another path that already exposes the same data or failure. When the PR changes those lines or that function, the finding passes this check and its action is Skip (`pre-existing`), or Ask if it is serious.
5. **`intended`**: the spec chose this behaviour. An ambiguous spec makes the finding Ask. A side effect the spec never addressed passes this check.
6. **`not-a-standard`**: the finding claims a rule that the standards gathered in step 1 don't state, that tooling already enforces or deliberately exempts, or that `REVIEW.md` lists as do-not-flag. Merge order between PRs is never a finding.

## Actions

A finding that passes all six checks gets one action:

- **Blocker**: likely to happen, and the harm is data loss, a security hole, or a broken core flow. Fix before merge.
- **Post**: real and likely enough that the author would want to know.
- **Post (suggestion)**: a `trivial` finding whose fix fits a one-click `suggestion` you have run.
- **Ask**: the mechanism is real, but the intent is unclear or the likelihood uncertain.
- **Skip**: real but not worth raising, tagged `trivial`, `pre-existing`, or `smell`. Grade an indirect finding (a smell, a design opinion, a missing test) on the concrete harm behind it, which usually makes it Skip.

**Evidence** sets a ceiling. Prefer `ran`: a failing test, or a scratch script that exercises the code or library, when it takes minutes. Reproduce visual findings with a `screenshot`. A would-be Blocker or Post backed only by `read` becomes Ask, with "read only" stated.

**Severity** is yours, set before step 4. A trigger that needs a rare outage inside a narrow window is low, unless the harm is data loss or a breach. A bug that a deeper layer happens to mask keeps the severity of the bug itself.
