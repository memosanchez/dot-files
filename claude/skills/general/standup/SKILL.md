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
     --json number,title,url,body --jq '.[] | .body |= .[:1500]'

   # All of the user's open PRs, with the people (not bots) who acted on each
   gh api graphql -f q="author:@me org:<ORG> is:pr is:open" -f query='
     query($q: String!) { search(query: $q, type: ISSUE, first: 50) { nodes { ... on PullRequest {
       number title url isDraft createdAt headRefName body
       commits(last: 50) { nodes { commit { committedDate messageHeadline author { user { login } } } } }
       comments(last: 50) { nodes { createdAt author { login __typename } } }
       reviews(last: 100) { nodes { submittedAt state author { login __typename } } }
     } } } }' --jq '.data.search.nodes[]
       | .body |= .[:1500]
       | .commits = [.commits.nodes[].commit | [.committedDate, .author.user.login, .messageHeadline]]
       | .comments = [.comments.nodes[] | select(.author.__typename != "Bot") | [.createdAt, .author.login]]
       | .reviews = [.reviews.nodes[] | select(.author.__typename != "Bot") | [.submittedAt, .author.login, .state]]'
   ```

4. **Place each open PR.** It gets a first section bullet when the user opened
   it, pushed commits or replied on the target day. If it was opened earlier,
   describe the new work, or say they addressed feedback when it answered a
   review.

   Then give it one place in the later sections, the first that fits:
   - **Draft**: none.
   - **A teammate is waiting for an answer**: their latest review or comment
     is newer than the user's last push or reply, and isn't an approval:
     "Address review on".
   - **A teammate approved it** and hasn't asked for changes since: "Merge
     these in".
   - **It's waiting on review**: "Merge these in" when the user opened it,
     pushed or replied on the target day or later, otherwise Blockers.

5. **Write the first section.** One bullet per PR merged in step 3 and per open
   PR step 4 put here, based on the PR title and description. Start each with a
   past-tense verb for what the user did ("Fixed", "Added", "Removed"), the way
   they would say it out loud to a teammate. Name the thing a teammate would
   recognize, such as the screen or feature, not the internal part that
   changed. Keep it to roughly 12 words, but keep the small words ("the",
   "when", "so") even when that runs a word or two over. Add a brief why only
   when it fits. Do not restate the PR title verbatim or pad with context the
   reader does not need. End each bullet with the PR link in this exact form:
   `:github-pr:[<repo>#<number>](<pr-url>)`.

6. **Write the Today section.**
   - If step 4 put any PR under "Merge these in", start with
     `* Merge these in :crossed_fingers:`. Under it, add one sub-bullet per
     PR:
     `    * Always-clickable Save button :github-pr:[web#254](<pr-url>)`.
   - Each PR step 4 put under "Address review on" gets its own bullet:
     `* Address review on the comps table sort :github-pr:[web#254](<pr-url>)`.
   - The user's started Linear issues (use the Linear tools, filtered to
     assignee = user, state started) that have no open PR each get their own
     top-level bullet: ticket link plus its title or a short phrase. Match
     issues to PRs by the issue identifier in the PR branch name
     (`headRefName`). Linear state can be stale, so first check whether the
     ticket's branch already merged
     (`gh pr list --repo <ORG>/<repo> --state merged --head <gitBranchName>`).
     If it did, leave the ticket out and tell the user, outside the standup
     message, that it looks shipped and probably needs closing.
   - Always end with `* Pull from Backlog`.

7. **Write the Blockers section.** Each PR step 4 put here gets a
   bullet:
   `* Approval on the staging password rotation :github-pr:[web#254](<pr-url>)`.
   Add anything the user explicitly mentions, e.g.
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
- Every PR link comes after a few words that say what the PR is, and names
  its repo, without the org: `web#243`, never just `#243`.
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
    * Bank data required for the Financials step :github-pr:[web#243](https://github.com/acme/web/pull/243)
* [ENG-460](https://linear.app/acme/issue/ENG-460) Add welcome screen to onboarding flow
* Pull from Backlog

Blockers:
* Approval on the welcome email copy :github-pr:[web#240](https://github.com/acme/web/pull/240)
```
