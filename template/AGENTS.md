# {{HOME_NAME}}

{{OWNER}}'s home repo. Start every agent session here. It holds the shared rules, the shared skills and one pointer per repo. Pattern: Matt Pocock, [The Home Repo Pattern](https://www.aihero.dev/the-home-repo-pattern). Plan and open decisions: `docs/plan.md`.

## House rules

- {{OWNER}} is the only principal. Verify before claiming: run the command, read the file.
- **Report style.** Start every report and answer with a TL;DR. Then, in plain words: what happened, what is checked (and how), what {{OWNER}} needs to decide. No padding.
- **Hard gates.** Get {{OWNER}}'s explicit yes, per action, before you: delete anything; push or merge to a default branch; deploy; send email or messages; spend money; change access or security; make anything public or create share links; force-push. Pushing your own work branch and opening its pull request needs no separate yes. Full list and the standing exceptions: `GUARDRAILS.md`.
- **Secrets** live in a password manager only. Name items by vault and title; leave `.env` and other secret files unread.
- **Branches.** One task, one worktree, one branch, in every repo, this one included, made from `origin/main` right after `git fetch --prune origin` (without a remote: from the local `main`). {{OWNER}} decides merges, unless a repo's `docs/agents/repo.md` says `| Merge | agent after checks pass |` (only {{OWNER}} sets that). After a merge (checked on GitHub, not taken from chat) delete the merged branch and its worktree. Full flow: `docs/git-workflow.md`.
- **Issues** hold questions, bugs and things to build, and close as soon as they can: `docs/issues.md`.
- **Code** in any repo {{OWNER}} owns follows `CODING-STANDARDS.md`. A repo's own `AGENTS.md` may list exceptions.
- **Done means verified.** Run the repo's checks from its `docs/agents/verify.md`, prove websites with `/verify-site`, and report results, not hopes. `docs/verification.md`.
- **Decisions and where we left off** go in `wiki/<repo>/` (rules: `wiki/README.md`). Never write there that a branch or pull request waits for a review or a merge: it is out of date once merged, so say it in your report instead. End a session with `/wrap-up` here, `/devhome:wrap-up` in any other repo (the plugin is off in this repo, so its skills load here without the `devhome:` prefix).
- **Memory** holds only personal working preferences, one fact per note with the reason; decisions go in the wiki. Check a memory still holds before acting on it. Rules: `docs/memory.md`.
- **Skills** live in `plugins/devhome/skills/` (the `devhome` plugin, installed once per machine, loads in every repo): this setup's own skills plus starter skills from superpowers, Matt Pocock's skills and pstack. Full sets installed as their own plugins replace their starter copies. `.claude/skills` links to each one so they also load here. `docs/skills.md` says what each does and how to update the starter skills (`scripts/update-skills.sh`, reviewed, then applied only on {{OWNER}}'s yes); update it, and bump the version in `plugins/devhome/.claude-plugin/plugin.json`, whenever a skill changes.
- **Repos** carry only their own config in `docs/agents/` (issue tracker, triage labels, domain, verify, repo facts including who merges and production and staging). Each repo has its own `GLOSSARY.md` and `docs/adr/` once terms or decisions get settled (`docs/agents/domain.md`). Onboard or repair a repo with `/setup-repo` from this repo; `scripts/repo-check.sh` reports drift.

## Workspace

Repos live in `"{{REPOS}}/<name>"`, one clone per repo, named like its remote.

- Repo missing at its path: clone it there.
- Parallel work in one repo: `git fetch --prune origin` first, then a git worktree from `origin/main` inside that clone, at `.worktrees/<branch>` with `/` replaced by `-` (branch `claude/fix-x` goes in `.worktrees/claude-fix-x`). Keep `.worktrees/` out of `git status` by adding it to the clone's `.git/info/exclude`, not to `.gitignore`.
- Before changing a repo, read its own `AGENTS.md` or `CLAUDE.md`.

Shared terms: `GLOSSARY.md`. Decisions that span repos: `docs/adr/`. Per-repo context and decisions: `wiki/<repo>/` (`index.md` to pick up again, `decisions.md` for the why). Rules: `wiki/README.md`.

## Other repos

<!-- One line per repo, Matt's format:
- <name> (<what it is>): "{{REPOS}}/<name>". Clone from <clone url> if missing.
-->
