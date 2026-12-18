# How this home repo works

A plain-language tour, for {{OWNER}} and for any agent new to this setup. The agent that set this repo up walked through this page with you; come back to it any time.

## The idea in one minute

You always start your coding agent **here**, in the home repo. It knows your rules, your skills and where every other repo lives (one pointer per repo in `AGENTS.md`). When you ask for work in another repo, the agent goes there, reads that repo's own `AGENTS.md`, makes a **worktree and branch** for the task, does the work, proves it, and hands it back to you as a pull request. You decide what gets merged. After a merge, the agent cleans up the branch and the worktree. At the end of a session, `/wrap-up` writes down what was decided and where you left off, so the next session can start cold.

The pattern is Matt Pocock's [home repo](https://www.aihero.dev/the-home-repo-pattern). This setup adds guardrails, verification, a wiki and a few skills on top.

## The pieces, and why each one is there

| Piece | What it is | Why |
|---|---|---|
| `AGENTS.md` | House rules and the repo pointers. `CLAUDE.md` just includes it. | One place every agent reads first. |
| `GUARDRAILS.md` + git hook | Actions that need your yes (delete, merge, deploy, public, spend...). The hook blocks force-push and similar; one approved command can pass. | Agents move fast; the few things that can't be undone wait for you. |
| `CODING-STANDARDS.md` | Smallest change, no hidden errors, CI everywhere, staging for production, done means verified. Points at the principle skills. | The same bar in every repo, written once. |
| `docs/git-workflow.md` | Branch, worktree, pull request, merge (yours), check the merge on GitHub, delete branch and worktree. | Parallel agents without collisions, and no rot from old branches. |
| `docs/verification.md` | The rule, the habit, the per-repo checks and the website driver. | "It should work" is not done. |
| `plugins/home/` | Your shared skills as one Claude Code plugin, installed once per machine, loaded in every repo. | Skills stay identical everywhere and versioned in git, instead of copied per repo. |
| `docs/agents/` in each repo | Five small files: issue tracker, triage labels, domain docs, how to verify, repo facts. | The shared skills stay the same; each repo only describes itself. |
| `wiki/` | Per repo: `index.md` (where we left off) and `decisions.md` (what you decided and rejected). | The next session, or the next agent, doesn't reopen settled questions. |
| `GLOSSARY.md`, `docs/adr/` | Your words, and decisions that span repos. | Agents use your language. |
| `scripts/repo-check.sh` | A read-only report of drift across all repos. | Setup decays quietly; this makes it visible. |

## Day to day

| You want to... | Say or run |
|---|---|
| Work in a repo | Start the agent here and name the repo and task. |
| Add a new repo | `/home:setup-repo <name or git URL>` |
| Check the whole setup | `sh scripts/repo-check.sh` (or ask "run repo check") |
| Pin down a fuzzy idea | `/grill-with-docs` or `/grilling` (Matt's skills) |
| Prove a website change | "verify the site" (`verify-site`) |
| End a session | `/home:wrap-up` |
| Change a shared skill | Edit it in `plugins/home/skills/`, update `docs/skills.md`, bump `plugin.json`, then `claude plugin update home@home`. |

## What the agent will always ask you first

Deleting anything, merging or pushing to a default branch, deploying, sending messages, spending money, changing access, making anything public, force-pushing. The list is in `GUARDRAILS.md`; change it there.

## Making it yours

Everything here is a starting point. Edit `AGENTS.md`, `GUARDRAILS.md` and `CODING-STANDARDS.md` to match how you work, and record why in `wiki/{{HOME_NAME}}/decisions.md`.
