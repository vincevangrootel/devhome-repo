## Agent setup

Home repo: `"{{HOME}}"`. Shared skills come from the `devhome` plugin; this repo adds only its config in `docs/agents/`: issue tracker (`issue-tracker.md`, `triage-labels.md`), domain docs (`domain.md`), how to verify (`verify.md`), repo facts (`repo.md`).
Rules for every agent: the home repo's `AGENTS.md`, `GUARDRAILS.md` and `CODING-STANDARDS.md`.
Changes: never on the default branch. One task, one branch `<agent>/<task>`, in its own worktree at `.worktrees/<agent>-<task>`, made from `origin/main` right after `git fetch --prune origin`; the home repo's `docs/git-workflow.md` has the commands. The same goes for changes to the home repo: use a worktree there, never switch its checkout to another branch.
Commits: before the first one, run `git config user.name` and `git config user.email`. If either prints nothing, use the **Commit as** line in the home repo's `AGENTS.md` for every commit and merge, or ask {{OWNER}} when there is none. Otherwise git uses the computer's account name.
Decisions and where we left off: home repo `wiki/{{NAME}}/`. Read its `decisions.md` before changing how something works, and add an entry there when {{OWNER}} decides something, on a branch of the home repo, never on its `main`.
