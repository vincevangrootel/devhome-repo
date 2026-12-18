# Issue tracker: GitHub

Issues for this repo live in GitHub Issues ({{REPO_SLUG}}). Use the `gh` CLI. How issues flow: the home repo's `docs/issues.md`.

## Before the first issue of a session

Check the target: `gh repo view --json nameWithOwner`. File only into {{OWNER}}'s own repos. In a fork, `gh` can default to the upstream parent; if the target is not {{OWNER}}'s repo, stop and ask.

## Conventions

- **Create**: `gh issue create --title "..." --body "..." --label needs-triage`. Body: what and why, what done looks like, links.
- **Read**: `gh issue view <n> --json number,title,body,labels,comments`.
- **List**: `gh issue list --state open --json number,title,labels --label <label>`.
- **Comment**: `gh issue comment <n> --body "..."`.
- **Labels**: `gh issue edit <n> --add-label "..."` / `--remove-label "..."`. Names: `docs/agents/triage-labels.md`.
- **Sub-issue**: `gh issue create --parent <n> ...` (gh 2.94+). Older gh: put `Part of #<parent>` at the top of the child body.
- **Blocking**: `gh issue edit <child> --add-blocked-by <blocker>` (gh 2.94+). Older gh: a `Blocked by: #<n>` line at the top of the child body. An issue is unblocked when every blocker is closed.
- **Close**: first `gh issue comment <n> --body "<what was done, with the pull request>"`, then `gh issue close <n>`. A pull request that fixes it says `Closes #<n>` in its body, so the merge closes it.

## When a skill says "publish to the issue tracker"

Create a GitHub issue as above. "Fetch the ticket" means **Read**.
