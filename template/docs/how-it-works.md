# How this home repo works

A plain-language tour, for {{OWNER}} and for any agent new to this setup. Short on time? Read "Day to day".

## The idea in one minute

You always start your coding agent **here**, in the home repo. It knows your rules, your skills and where every other repo lives (one pointer per repo in `AGENTS.md`). When you ask for work in another repo, the agent goes there, reads that repo's own `AGENTS.md`, makes a **worktree and branch** for the task, does the work, proves it, and hands it back to you as a pull request. You decide what gets merged (per repo you can choose to let agents merge once every check passes). After a merge, the agent cleans up the branch and the worktree. At the end of a session, `/wrap-up` writes down what was decided and where you left off, so the next session can start cold.

The pattern is Matt Pocock's [home repo](https://www.aihero.dev/the-home-repo-pattern). This setup adds guardrails, verification, a wiki and a few skills on top.

## The pieces, and why each one is there

| Piece | What it is | Why |
|---|---|---|
| `AGENTS.md` | House rules and the repo pointers. `CLAUDE.md` just includes it. | One place every agent reads first. |
| `GUARDRAILS.md` + git hook | Actions that need your yes (delete, merge, deploy, public, spend...). The hook blocks force-push and similar; one approved command can pass. | Agents move fast; the few things that can't be undone wait for you. |
| `CODING-STANDARDS.md` | Smallest change, no hidden errors, CI everywhere, staging for production, done means verified. Points at the principle skills. | The same bar in every repo, written once. |
| `docs/git-workflow.md` | Branch, worktree, pull request, merge (yours), check the merge on GitHub, delete branch and worktree. | Parallel agents without collisions, and no rot from old branches. |
| `docs/verification.md` | The rule, the habit, the per-repo checks and the website driver. | "It should work" is not done. |
| `plugins/devhome/` | Your shared skills as one Claude Code plugin, installed once per machine, loaded in every repo: this setup's own skills plus starter skills from superpowers, Matt Pocock and pstack. The full sets install as their own plugins. | Skills stay identical everywhere and versioned in git, instead of copied per repo. `scripts/update-skills.sh` fetches newer versions, shows what changed, and applies them only on your yes. |
| `docs/agents/` in each repo | Five small files: issue tracker, triage labels, domain docs, how to verify, repo facts (including who merges, production and staging). | The shared skills stay the same; each repo only describes itself. |
| `docs/issues.md` | Issues hold questions, bugs and things to build, with five triage labels, and close as soon as they can. | Work flows instead of piling up. |
| `docs/plan.md` | The plan and the open decisions. | One place to see where this is going. |
| `wiki/` | Per repo: `index.md` (where we left off) and `decisions.md` (what you decided and rejected). Work that runs in stages uses ICM folders (`wiki/README.md`, Staged work). | The next session, or the next agent, doesn't reopen settled questions. |
| `docs/memory.md` | What goes in the agent's memory (personal preferences, with the reason) and what goes in the wiki (decisions). | Memory stays on one machine; anything others need must be in git. |
| `GLOSSARY.md`, `docs/adr/` | Your words, and decisions that span repos. Each repo gets its own too, once terms get settled. | Agents use your language. |
| `scripts/repo-check.sh` | A read-only report of drift across all repos. | Setup decays quietly; this makes it visible. |

## Day to day

| You want to... | Say or run |
|---|---|
| Work in a repo | Start the agent here and name the repo and the task: "In my-app, fix the login error." |
| Add a new repo | `/setup-repo <name or git URL>` in the home repo, one repo at a time |
| Check the whole setup | "check the repos" (`repo-check`) |
| Sort the open issues | `/triage` |
| Update the starter skills | "update the starter skills": the agent shows what changed, you say yes (`docs/skills.md`) |
| Pin down a fuzzy idea | `/grill-with-docs`: it asks you questions until the idea is clear |
| Prove a website change | "verify the site" (`verify-site`) |
| End a session | `/wrap-up` in the home repo, `/devhome:wrap-up` in any other repo |
| Change a shared skill | "change the <name> skill so that ..." (`docs/skills.md` has the steps) |
| Update this setup from the kit | "Clone https://github.com/vincevangrootel/devhome-repo to ${TMPDIR:-/tmp}/devhome-repo and update my home repo by following Update in its SETUP.md." |

## What the agent will always ask you first

Deleting anything, merging or pushing to a default branch, deploying, sending messages, spending money, changing access, making anything public, force-pushing. The list is in `GUARDRAILS.md`; change it there.

## Making it yours

Everything here is a starting point. Edit `AGENTS.md`, `GUARDRAILS.md` and `CODING-STANDARDS.md` to match how you work, and record why in `wiki/{{HOME_NAME}}/decisions.md`.
