---
name: wrap-up
description: "End a work session cleanly. Checks what this session left behind (decisions not logged, wiki pages out of date, branches and worktrees to clean, unfinished work, unproven claims, skill changes not recorded, lessons not in memory, background work still running), shows one plan, and acts only on the groups the user approves. Use for /wrap-up."
disable-model-invocation: true
---

# Wrap up

Close a work session so the next one can start cold. Two phases: **check** (read-only), then **act** (only what {{OWNER}} approves). Plain words, short summary first.

`HOME_REPO` is `"{{HOME}}"`. `REPO` is each repo this session touched; there can be several.

## Hard rules

- The check phase changes nothing: no edits, commits, pushes, issues or deletions.
- Follow `HOME_REPO/GUARDRAILS.md`. Without asking you may delete only a merged branch and its worktree (standing exception). Every other deletion is a separate item approved by name.
- Never merge, unless the repo's `docs/agents/repo.md` says `| Merge | agent after checks pass |` and every check passed (`HOME_REPO/docs/git-workflow.md`). Push and open a pull request only inside a group {{OWNER}} approved.
- Each repo's own `AGENTS.md` wins where it sets its own workflow.
- Only real decisions get logged: something {{OWNER}} chose in this chat, or a choice a merged pull request states. Never invent a reason; write "not recorded".
- Nothing private goes into a public repo (`gh repo view --json visibility`).
- A repo with no remote (`git remote` prints nothing) has no pushes, pull requests or issues: skip those items for it, commit locally, and say what waits for a remote. Check a merge there with `git branch --merged <default branch>` instead of `gh pr view`, and delete only with `git branch -d`.

## 1. Check (read-only)

First run `git fetch --prune origin` in each repo touched and in the home repo (skip one without a remote). It changes no files, and without it merged work still looks open. Read the wiki pages as they are on the home repo's `origin/main` (`git show origin/main:wiki/<repo>/index.md`), not in its checkout, which can be behind. Then, for each repo touched:

1. **Decisions.** Every decision {{OWNER}} made in this chat, compared with `HOME_REPO/wiki/<repo>/decisions.md`. Missing ones become draft entries in the format of `HOME_REPO/wiki/README.md`. A decision that spans repos becomes a draft ADR in `HOME_REPO/docs/adr/`; a new shared term becomes a draft `GLOSSARY.md` line.
2. **Wiki.** Draft a new "Where we left off" (dated, three to five lines: the last thing done, the next step) and "Open" items for `HOME_REPO/wiki/<repo>/index.md`; close Open items this session finished. Never write that a branch or pull request waits for a review, a merge or a decision ("Merge pull request #2", "PR #3 waits for Sam's review", "Next: review the open pull requests"), in "Where we left off" or in "Open": it is out of date once merged. Name the open pull request in group F instead, not on a wiki page. Draft one entry for `HOME_REPO/wiki/log.md`.
3. **Git state.** In the repo and each worktree this session created: uncommitted changes, commits not pushed, branches pushed without a pull request, open pull requests and their checks (`gh pr list --author @me --state all`, `gh pr checks`). Do the same for the home repo's own branches that hold wiki changes. Merged branches whose local branch, remote branch or worktree still exists go to cleanup, also ones an earlier session left in these repos (`git branch --merged <default branch>`, and `git branch -r --merged origin/<default branch>` for the remote ones; GUARDRAILS allows deleting any merged branch).
4. **Unfinished work.** Anything started or promised and not done, bugs found and not fixed, follow-ups {{OWNER}} mentioned. Each becomes a draft issue: repo, title, a short body (context, what is left, links), labels from the repo's `docs/agents/triage-labels.md`. Skip anything already in an open issue (`gh issue list --search`). Also list open issues this session finished: each gets a closing comment (what was done, with the pull request) and is closed. Rules: `HOME_REPO/docs/issues.md`.
5. **Claims.** Every "done", "works", "deployed" or "fixed" in this chat without a check where it runs (`HOME_REPO/docs/verification.md`: a deployed site is checked on the deployed site, not locally). List each with the check that would prove it.
6. **Skills.** If a skill was added or changed: is its row in `HOME_REPO/docs/skills.md` current, and is the version in `plugins/devhome/.claude-plugin/plugin.json` bumped? Run `HOME_REPO/scripts/repo-check.sh` and keep only findings this session caused.
7. **Memory.** Preferences, corrections or lessons from {{OWNER}} in this chat not yet in the agent's memory. Read only this project's memory, never other projects' memory folders. Follow `docs/memory.md` in the home repo: a decision about a repo goes to its wiki `decisions.md` (group A), not to memory; one fact per note, with why and how to apply it; nothing the repo or git history already records.
8. **Loose ends.** Background tasks, agents and terminals this session started that are still running or waiting on {{OWNER}}.

## 2. Show the plan

One message. Start with a summary: how many items per group, and anything that needs more than a yes. Then one section per group that has items, each item one line:

- **A. Wiki and decisions.** Every draft entry and line, in full (they are short). No "merge" item among them: a pull request to merge goes in group F.
- **B. Issues.** One line per issue to open: repo, title, why; one line per issue to close, with the comment. For a public repo, show the full draft.
- **C. Git.** Commits to make, branches to push, pull requests to open. Merged branches to delete (standing exception) marked as such; anything else to delete listed by name for a separate yes.
- **D. Skills.** The fixes from step 6.
- **E. Memory.** The notes to save.
- **F. For {{OWNER}} only.** Unproven claims, work waiting on them, pull requests to decide. The agent does nothing here.

Ask once: "Approve which groups? Name items to drop." Then stop and wait.

## 3. Act

Only the approved groups, minus any items {{OWNER}} named, in this order: git, issues, then the wiki. The wiki comes last so it records what really happened, with the links: never write "next: push" and then push.

- **Git:** commit, push, open pull requests. Before the first commit in a repo, the home repo included, run `echo "name=[$(git config user.name)] email=[$(git config user.email)]"`; empty brackets mean unset: use the **Commit as** line in `HOME_REPO/AGENTS.md`. Clean up merged branches per `HOME_REPO/docs/git-workflow.md`: first confirm each merge with `gh pr view <n> --json state` (must be `MERGED`), then `git worktree remove`, `git branch -d` and `git push origin --delete`, never forced. All three, for every branch: `git ls-remote --heads origin` must no longer list it. Then bring the local default branch up to date in each repo touched and in the home repo: `git pull --ff-only` in a clone that has it checked out with no uncommitted changes; otherwise leave it and say so.
- **Issues:** confirm the target with `gh repo view --json nameWithOwner` ({{OWNER}}'s own repo only), then create and close them per the repo's `docs/agents/issue-tracker.md`.
- **Wiki, decisions, ADR, glossary:** on a home repo branch `claude/wrap-up-<repo>-<YYYY-MM-DD>`, made from the just fetched `origin/main` (the local `main` without a remote), in a worktree at `HOME_REPO/.worktrees/claude-wrap-up-<repo>-<YYYY-MM-DD>`, one commit, then push and open a pull request. Before that commit, run `grep -niE '(merge|review|wait|decide|decision).*(claude/|pull request|PR #?[0-9]|/pull/)|(claude/|pull request|PR #?[0-9]|/pull/).*(merge |review|wait|decide)' wiki/<repo>/index.md` in the worktree, and rewrite or delete every line it prints that says a branch or pull request is waiting, also ones an earlier session left. A plain fact with a link ("Added opening hours in pull request #4") may stay. New entries go directly under the `New entries` line in `wiki/log.md` and in `decisions.md` (directly under `## Log` when it has no such line; add the line then): newest first. Merging stays with {{OWNER}}.
- **Memory:** save each note in the agent's memory system.

## 4. Hand over

A short report: what was done (with pull request and issue links), what was skipped and why, what waits on {{OWNER}}, and one line on where the next session starts. List created issues and pull requests back from `gh` before claiming them.
