# Git workflow: branch, review, merge, clean up

How every agent moves a change from idea to the default branch, in every repo the home repo points to. A repo's own `AGENTS.md` wins where it sets its own workflow. Hard gates: `GUARDRAILS.md`.

## The life of a change

1. **One task, one worktree, one branch.** Name the branch `<agent>/<task>` (for example `claude/invoice-parser`). The worktree lives inside the repo's clone at `.worktrees/<branch with / as ->`:
   ```sh
   git -C "<repo>" fetch --prune origin   # skip without a remote; else you start from an old main
   git -C "<repo>" worktree add ".worktrees/claude-invoice-parser" -b claude/invoice-parser origin/main
   ```
   `.worktrees/` is in the clone's `.git/info/exclude`, so it never shows in `git status`. Never work on the default branch directly; parallel agents each get their own worktree.
2. **Prove it.** Run the repo's checks from `docs/agents/verify.md` (and for a site, `/verify-site`). Follow `CODING-STANDARDS.md`, "Done means verified".
3. **Leave a trace before you stop.** Commit, push the branch, and end with one line: what changed, what is checked, what {{OWNER}} must decide. Open a pull request when the work is ready for review. The pull request says what changed, how it was proven (commands and results), what is not verified, and `Closes #<n>` for each issue it finishes (`docs/issues.md`).
4. **Who merges.** Each repo's `docs/agents/repo.md` has a `| Merge |` row.
   - `owner` (the default, and what a missing row means): {{OWNER}} decides merges. No merge to the default branch, no push to it, no approval of a pull request without {{OWNER}}'s yes for that pull request. Do not nudge: report the state and stop. When {{OWNER}} wants it merged, they say so or merge it themselves.
   - `agent after checks pass`: the agent may merge its own pull request once every check in `docs/agents/verify.md` and CI passes, and for a site `verify-site` proved it. Any failing, skipped or missing check means no merge: report and stop. This is a deliberate choice {{OWNER}} makes per repo, recorded with its date in `wiki/<repo>/decisions.md`; an agent never changes the row, and suggests it only when asked.
5. **Check the merge really landed** before any after-merge step. "Merged" in chat is not proof:
   ```sh
   gh pr view <n> --json state,mergedAt,mergeCommit
   ```
   `state` must be `MERGED`. If not, say so and stop.
6. **Clean up after the merge** (standing exception in `GUARDRAILS.md`, no extra yes needed): delete the merged pull request's head branch, whoever created it (bots such as Dependabot included), and its worktree.
   ```sh
   git -C "<repo>" worktree remove ".worktrees/claude-invoice-parser"   # never --force
   git -C "<repo>" branch -d claude/invoice-parser                       # -d, never -D
   git -C "<repo>" push origin --delete claude/invoice-parser            # skip if GitHub already deleted it
   git -C "<repo>" switch main && git -C "<repo>" pull --ff-only
   ```
   If `worktree remove` refuses (uncommitted changes) or `branch -d` refuses (not merged), stop and ask: that work is not safe to drop. Everything else (unmerged branches, other people's worktrees, stale branches) waits for {{OWNER}} by name.

## Why it is built this way

- **Worktrees inside the clone** keep every repo's work in one place and let several agents work in one repo at once without stepping on each other (Matt Pocock's home repo pattern).
- **The human decides merges by default** because the default branch is what deploys and what every other agent starts from. Agent merge exists for repos where the checks are strong enough to trust; choosing it is the owner's call, written down, never drift.
- **Checking the merge on GitHub** first, because "it's merged" can be wrong (a failed merge, the wrong pull request, a merge queue still running), and cleanup after a false merge deletes unmerged work.
- **Agents delete merged branches themselves** because a merged branch is safe to drop by definition, and leftover branches and worktrees are how a setup rots. A plain `worktree remove` refuses when there are uncommitted changes. `-d` is a weaker check than it looks: for a pushed branch git compares with its remote copy, not with `main`. The check in step 5 is what makes the delete safe, so never skip it.

## What the git guard blocks

`plugins/devhome/hooks/block-dangerous-git.sh`, active in every repo, blocks force-push, hard reset, `git clean -f`, force-deleting a branch, force-removing a worktree, discarding all changes, clearing the stash, deleting a ref, and rewriting history with `git filter-branch` or `git filter-repo`. Restoring a whole folder (`git restore src`, `git checkout src`) or a quoted wildcard (`git restore '*.html'`) counts too, and so does `git rm -f`; named files do not. A commit, merge, revert, cherry-pick or rebase is blocked when git has no `user.name` or `user.email` and the command does not pass them: use the **Commit as** line in `AGENTS.md`. That block needs no yes. One approval covers one command: whatever is chained after it or runs inside it is still checked. To run one anyway, stop, say what would be lost and ask {{OWNER}} for that exact command. The request that led to the block is not the yes. After an explicit yes in a new message, rerun it with `GIT_GUARD_APPROVED=1` in front. One yes covers one command.

## Weekly tidy (optional)

Once a week, list for {{OWNER}}: worktrees with no commit for three days, uncommitted changes, branches pushed without a pull request, pull requests open more than two days or with failing checks, merged branches not cleaned up. Remove only the merged ones; everything else waits for {{OWNER}} to pick. `/wrap-up` does the same for one session.
