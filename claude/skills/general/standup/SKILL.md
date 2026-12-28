---
name: standup
description: Generate a copy-pasteable Slack standup message from the user's GitHub activity in their work org on the previous working day. Use when the user asks for a standup, daily standup, Slack standup, or daily update.
---

# Slack Standup

Build a Slack standup message from the user's GitHub activity. Work only:
never include anything outside the work org.

## Workflow

1. **Find the work org.** In a repo, it's the GitHub owner:
   `gh repo view --json owner,isInOrganization`. In a folder that holds
   repos, it's the owner in their remotes:

   ```bash
   find . -maxdepth 3 -name .git -prune -execdir git remote get-url origin \; 2>/dev/null | sort -u
   ```

   Ask the user which org to cover when neither gives exactly one org, or
   `isInOrganization` is false.

2. **Find the target day.** The previous working day, based on today's date
   from the environment context. On Monday the target day is Friday (include
   weekend activity too if there is any).

3. **Collect GitHub activity** with the `gh` CLI (replace `<ORG>` with the
   work org and `<DAY>` with the target day as `YYYY-MM-DD`):

   ```bash
   # PRs merged on the target day
   gh search prs --author=@me --owner=<ORG> --merged --merged-at=<DAY> \
     --json number,title,url,repository

   # All of the user's open PRs
   gh search prs --author=@me --owner=<ORG> --state=open \
     --json number,title,url,repository,createdAt,updatedAt
   ```

4. **Sort each open PR into a bucket:**
   - **Opened on the target day**: goes in the first section as a bullet
     describing the work.
   - **Opened earlier, with activity on the target day** (`updatedAt` on or
     after the target day): check what happened with
     `gh pr view <N> --repo <ORG>/<repo> --json commits,comments,reviews`.
     If the user pushed commits or replied on the target day, add a first
     section bullet about addressing feedback, e.g.
     `* Addressed review feedback on the financial performance step move :github-pr:[web#254](<pr-url>)`
   - **Opened earlier, no activity from anyone on the target day**
     (`updatedAt` before the target day): it is stuck waiting on review.
     Add a Blockers entry: `* Approval on :github-pr:[<repo>#<number>](<pr-url>)`

5. **Write the first section.** One bullet per merged or active PR from
   steps 3 and 4, based on the PR title and description. Start each with a
   past-tense verb for what the user did ("Fixed", "Added", "Removed"), the
   way they would say it out loud to a teammate. Name the thing a teammate
   would recognize, such as the screen or feature, not the internal part that
   changed. Keep it to roughly 12 words, but keep the small words ("the",
   "when", "so") even when that runs a word or two over. Add a brief why only
   when it fits. Do not restate the PR title verbatim or pad with context the
   reader does not need. End each bullet with the PR link in this exact form:
   `:github-pr:[<repo>#<number>](<pr-url>)`.

6. **Write the Today section.**
   - If any of the user's PRs in the message are still open, start with
     `* Merge these in :crossed_fingers:`. Under it, add one sub-bullet per
     open PR that has a matching Linear ticket, as a link plus a short
     phrase: `    * [ENG-475](https://linear.app/acme/issue/ENG-475) always-clickable Save button`.
     Match PRs to tickets by the issue identifier in the PR branch name
     (`gh pr view <N> --repo <ORG>/<repo> --json headRefName`). A PR
     with no ticket in its branch name gets no sub-bullet.
   - The user's other started Linear issues (use the Linear tools, filtered
     to assignee = user, state started) that have no matching open PR each
     get their own top-level bullet: ticket link plus its title or a short
     phrase. Linear state can be stale, so first check whether the ticket's
     branch already merged
     (`gh pr list --repo <ORG>/<repo> --state merged --head <gitBranchName>`).
     If it did, leave the ticket out and tell the user, outside the standup
     message, that it looks shipped and probably needs closing.
   - Always end with `* Pull from Backlog`.

7. **Write the Blockers section.** Stale PRs from step 4 appear as
   `Approval on` entries. Add anything the user explicitly mentions, e.g.
   `Alignment on ENG-460 (Welcome screen)`. If there is nothing, write `None`.

8. **Output** the finished message in a fenced code block so it can be
   copied into Slack as-is. Never post it anywhere; output in chat only.

## Format rules

- Section headers on their own line: `Yesterday:`, `Today:`, `Blockers:`.
  Use `Previously:` instead of `Yesterday:` when the covered day is not
  literally yesterday (e.g. a Monday standup covering Friday).
- Bullets use `* `. Sub-bullets are indented four spaces. One short phrase
  each, roughly 12 words. Plain everyday words, no semicolons, no em dashes.
- Linear tickets are always links, with the URL Linear gives for the issue:
  `[ENG-424](https://linear.app/acme/issue/ENG-424)`.
- Every PR link names its repo, without the org: `web#243`, never just
  `#243`.
- `:github-pr:` and `:crossed_fingers:` are Slack emoji codes; keep them as
  literal text.

## Example output

```
Yesterday:
* Required bank data, not just a connection, for the Financials step :github-pr:[web#243](https://github.com/acme/web/pull/243)
* Added an onboarding error boundary for faster step recovery :github-pr:[web#244](https://github.com/acme/web/pull/244)
* Addressed review feedback on the Save & Continue fix :github-pr:[web#245](https://github.com/acme/web/pull/245)

Today:
* Merge these in :crossed_fingers:
    * [ENG-441](https://linear.app/acme/issue/ENG-441) bank data required for the Financials step
* [ENG-460](https://linear.app/acme/issue/ENG-460) Add welcome screen to onboarding flow
* Pull from Backlog

Blockers:
* Approval on :github-pr:[web#240](https://github.com/acme/web/pull/240)
```
