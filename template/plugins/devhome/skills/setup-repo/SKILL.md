---
name: setup-repo
description: Onboard a repo into the home repo setup, or repair one. Clones it to the right path, writes its docs/agents/ config (issue tracker, triage labels, domain, verify, repo facts with who merges and staging) asking only what it cannot detect, creates the triage labels on GitHub, adds the AGENTS.md pointer block, registers it in the home repo and its wiki, excludes .worktrees, and dry-runs its checks. Use for "/setup-repo <name or git URL>", "add this repo", "onboard <repo>", or to fix repo-check findings for one repo.
disable-model-invocation: true
---

# Set up a repo

Every repo gets the same shared skills (the `devhome` plugin) and carries only small config in `docs/agents/`. This skill writes that config. It is safe to run again: on a repo that already has the files it fills only what is missing and shows a diff for anything it would change.

Run it from the home repo, where it is `/setup-repo` (the `devhome` plugin is off there, so `/devhome:setup-repo` does not exist in that repo). Onboard one repo at a time: its `claude/register-<name>` branch must be merged into the home `main` before the next repo starts, or the two wiki index edits conflict.

Talk to the user directly ("you"), not about them by name; {{OWNER}} in this file is that user.

Input: a repo name or a git URL. `T` is this skill's `templates/` folder. `HOME_REPO` is `"{{HOME}}"`. `ROOT` is `"{{REPOS}}"`. Quote paths.

**During first setup** (`SETUP.md` of the kit, step 4) there are two differences. Register the repo with a commit on the home repo's `main` instead of on a branch (step 5), because the home repo is still being made. Everything else is the same.

## Hard rules

- Work on a branch, never on the default branch: `claude/setup-repo` in a worktree at `<repo>/.worktrees/claude-setup-repo`.
- Push only this skill's own branches, never a default branch. Never merge, delete or change access. End by reporting; {{OWNER}} decides. The one exception is the standing one in `HOME_REPO/GUARDRAILS.md`: once {{OWNER}} has merged a branch this skill made, do steps 5 and 6 of `HOME_REPO/docs/git-workflow.md` in full, without asking again: check that the merge landed, remove the worktree, `git branch -d`, delete the remote branch, and pull the default branch.
- Public repos (`gh repo view --json visibility`): nothing private goes into the files.
- Never read `.env` or other secret files. Secrets are named by password-manager vault and item title only.

## Steps

1. **Clone** if `ROOT/<name>` is missing: `git clone <url> "ROOT/<name>"`. Make sure `.worktrees/` is in `ROOT/<name>/.git/info/exclude` (append the line if absent). Run `git fetch --prune origin` (when there is a remote), then create the worktree and branch from the latest default branch.

2. **Detect**, without asking:
   - owner, repo, default branch, visibility: `gh repo view --json nameWithOwner,defaultBranchRef,visibility,sshUrl`. No GitHub remote: tracker is "none".
   - checks: the CI workflow in `.github/workflows/` first (copy its run commands), else `package.json` scripts (`format`, `lint`, `typecheck`, `test`), `pyproject.toml`, `Cargo.toml`, `go.mod`, shell scripts. Follow `HOME_REPO/CODING-STANDARDS.md` for the tool per language.
   - website: a framework or hosting config (`vite.config.*`, `next.config.*`, `astro.config.*`, `wrangler.*`, `netlify.toml`, `vercel.json`) or an `index.html`. Guess the start command and port.
   - existing files: `AGENTS.md`, `CLAUDE.md`, `docs/agents/*`, `GLOSSARY.md`, `docs/adr/`, `.claude/skills/`; in the home repo, an existing pointer and `wiki/<name>/`.
   - tools: for each check the standards call for, whether its tool is installed (`command -v`). A missing tool is reported in step 3 with the install command; install it only on {{OWNER}}'s yes, and never drop the check because the tool is missing.

3. **Ask**, in one message, numbered, each with your recommended answer so that "yes" accepts them all. Only what no file says already, usually these three:
   - **What is it?** One sentence; propose it from the README and the code.
   - **Does it run somewhere people rely on** (a live site, an app, a service, a scheduled job)? Propose what you detected. Only if yes, ask on: where, how it is deployed, how to see that a deploy worked, and whether it gets a staging copy to check changes on first (recommend yes; "no" is fine with a reason, such as "low stakes").
   - **Add automatic checks on GitHub (CI)?** Only when it has code and no CI workflow. Recommend yes with a GitHub remote, per `HOME_REPO/CODING-STANDARDS.md`. Without one, recommend a `CI exception:` line in its `AGENTS.md` and show it (for example `CI exception: no remote yet.`). Never pick one silently.

   Then one line with what you do unless they object: {{OWNER}} merges every pull request, and you create the five triage labels on GitHub (`triage-labels.md`). Their yes to the message covers both. Do not offer `agent after checks pass` as a choice; it exists, and {{OWNER}} can ask for it (`HOME_REPO/docs/git-workflow.md`). Secrets are "none known" unless a file names them.

4. **Write**, in the worktree:
   - `docs/agents/issue-tracker.md` from `T/issue-tracker.md` (`{{REPO_SLUG}}` is owner/repo; the template already has the brackets, so add none), `triage-labels.md` from `T/triage-labels.md`, `domain.md` from `T/domain.md` (`{{NAME}}` is the repo name). Always write all three. No remote: instead of the GitHub template, `issue-tracker.md` is just the title `# Issue tracker: none yet` and the line "No remote yet; issues and labels start when one is added (run `/setup-repo <name>` again then)." Still write `triage-labels.md`; skip only creating the labels. Matt Pocock's `/setup-matt-pocock-skills` (bundled) does the same job with more questions; use it instead if {{OWNER}} prefers.
   - **Labels**, unless {{OWNER}} objected: for each row of `triage-labels.md`, `gh label create <label> --force --description "<meaning>"` (`--force` updates a label that exists instead of failing).
   - `docs/agents/verify.md` from `T/verify.md`: `{{CHECKS}}` is the detected commands, one per line. `{{CHECKS_SOURCE}}` is "They are the commands CI runs." when they came from a CI workflow, otherwise "There is no CI yet; these are the commands found in the repo." Write only facts about the repo: a tool missing on this machine goes in your report, not in this file. For a website, `{{SITE_NOTE}}` is `T/site-block.md` filled in (start command with `{port}`, port, and for the home page one selector and text that only this site shows, such as `h1` and its heading, so another server on the port fails the check), read by the `verify-site` skill; otherwise the line `No website.` See `HOME_REPO/docs/verification.md`.
   - `docs/agents/repo.md` from `T/repo.md`. Kind is one of site, app, library, tooling, notes. Deploy: the command, then the read-only check that confirms it, or "none". Production and Staging: the addresses, `none`, or for staging `not needed: <reason>`. Merge: `owner`, or `agent after checks pass` only after {{OWNER}}'s explicit yes in this chat.
   - No `AGENTS.md`: create one with a title and the one-sentence purpose. Then append `T/agents-block.md` with `{{NAME}}` filled in, unless the file already points at `docs/agents/`. No `CLAUDE.md`: create it with the single line `@AGENTS.md`.
   - The CI answer from step 3: the workflow, or the `CI exception:` line {{OWNER}} approved, as its own line in `AGENTS.md`.
   - `.gitignore`: make sure it covers the caches and build output the repo's language makes when its checks run (Python: `__pycache__/`, `.venv/`, `.pytest_cache/`, `.ruff_cache/`; Node: `node_modules/`, plus the build folder its framework uses). Add only the missing lines, or create the file. Without them, a check run leaves files that block removing a worktree later.
   - Keep existing files. Add what is missing, show a diff for anything else and change it only on {{OWNER}}'s yes.

5. **Register** in the home repo, on a branch `claude/register-<name>` from the home repo's `origin/main` right after `git fetch --prune origin` (from the local `main` when there is no remote, or when it holds merges not pushed yet: `git log --oneline origin/main..main` lists them), in a worktree at `HOME_REPO/.worktrees/claude-register-<name>` (`.worktrees/` is in the home repo's `.git/info/exclude` too). Skip what exists; a repo with a pointer but no `wiki/<name>/` gets only the missing wiki files:
   - add the pointer under `## Other repos` in `AGENTS.md`: `- <name> (<one line>): "ROOT/<name>". Clone from <clone url> if missing.`
   - create `wiki/<name>/index.md` and `wiki/<name>/decisions.md` per `HOME_REPO/wiki/README.md`, filled from what you detected and {{OWNER}}'s answers. `decisions.md` records, with today's date: who merges (and, for agent merge, that {{OWNER}} chose it and why), production and staging, and any other choice from step 3. Add a line to `wiki/index.md`. In the home repo's own wiki page (`wiki/<home repo folder name>/index.md`), mark `<name>` as onboarded wherever it is listed as still to do. Do not add an item about merging either branch, `claude/setup-repo` or `claude/register-<name>`, to any wiki page: both are merged by the time anyone reads it. That includes "Open" and "Where we left off"; what waits on {{OWNER}} now goes in your report. Before you commit, `grep -rn 'Merge.*claude/' wiki/*/index.md` in the worktree must print nothing (`repo-check` reports it as `WIKI-MERGE`). New entries in `decisions.md` go directly under its `New entries` line (it sits right under `## Log`; keep that line in a new file): newest first. Take every time in a page header from `date -u +%Y-%m-%dT%H:%M:%SZ`; never make one up.

6. **Dry run** in the worktree: every command under `## Checks`, reporting each exit code; for a site, `verify-site` `launch`, `doctor`, `drive home`, `cleanup` with `--repo <worktree>`, then open one saved screenshot and say in one line what it shows; then `HOME_REPO/scripts/repo-check.sh`, keeping only lines for this repo. Until both branches are merged, repo-check reads the unchanged default branches and still shows NO-AGENTS, NO-CONFIG and NO-WIKI for this repo: that is expected, say so, and do not count it as a failure. A failure is reported as a failure, with its output. Never weaken a check to make it pass. Then run `git status --short` in the worktree: list any files it shows that the dry run left (build output, caches) and offer to remove them on {{OWNER}}'s yes, so they do not block removing the worktree later. If the repo's `.gitignore` does not cover them, offer to add those lines too. Files `.gitignore` already covers do not show there and do not block anything: leave them.

7. **Commit** on both branches (`Set up docs/agents for <name>`, `Register <name>`), adding only the files this skill wrote by name (never `git add -A`: the dry run can leave build output such as `__pycache__` behind). Commit as {{OWNER}}: run `echo "name=[$(git config user.name)] email=[$(git config user.email)]"` in that repo; empty brackets mean unset. Never infer the identity from `git log` or the email: git would fall back to the computer's account name. If either is unset, use the **Commit as** line in `HOME_REPO/AGENTS.md`, or ask {{OWNER}} when there is none, and commit with `git -c user.name="..." -c user.email="..." commit`. Pass the same two flags to any later merge. Never rewrite history to fix a wrong name: report it and ask. Then push both branches and open a pull request for each (`HOME_REPO/docs/git-workflow.md` step 3; during first setup only `claude/setup-repo`, and without a remote, neither). Then stop. Report in plain words: files written, checks run with results, labels created, what {{OWNER}} decides (merge, any skill copies `repo-check` flags as DUPLICATE). Remind them to merge `claude/register-<name>` before onboarding the next repo.

## Skill copies in the repo

If the repo has `.claude/skills/<s>/` and the `devhome` plugin has a skill with the same name, `repo-check` reports `DUPLICATE`. Removing the copy is a delete, so list it and wait for {{OWNER}}. A copy that was changed for this repo on purpose stays; say so in the repo's `AGENTS.md`.
