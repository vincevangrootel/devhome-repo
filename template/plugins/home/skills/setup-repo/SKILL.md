---
name: setup-repo
description: Onboard a repo into the home repo setup, or repair one. Clones it to the right path, writes its docs/agents/ config (issue tracker, triage labels, domain, verify, repo facts with who merges and staging) asking only what it cannot detect, creates the triage labels on GitHub, adds the AGENTS.md pointer block, registers it in the home repo and its wiki, excludes .worktrees, and dry-runs its checks. Use for "/setup-repo <name or git URL>", "add this repo", "onboard <repo>", or to fix repo-check findings for one repo.
disable-model-invocation: true
---

# Set up a repo

Every repo gets the same shared skills (the `home` plugin) and carries only small config in `docs/agents/`. This skill writes that config. It is safe to run again: on a repo that already has the files it fills only what is missing and shows a diff for anything it would change.

Input: a repo name or a git URL. `T` is this skill's `templates/` folder. `HOME_REPO` is `"{{HOME}}"`. `ROOT` is `"{{REPOS}}"`. Quote paths.

## Hard rules

- Work on a branch, never on the default branch: `claude/setup-repo` in a worktree at `<repo>/.worktrees/claude-setup-repo`.
- Never push, merge, delete or change access. End by reporting; {{OWNER}} decides.
- Public repos (`gh repo view --json visibility`): nothing private goes into the files.
- Never read `.env` or other secret files. Secrets are named by password-manager vault and item title only.

## Steps

1. **Clone** if `ROOT/<name>` is missing: `git clone <url> "ROOT/<name>"`. Make sure `.worktrees/` is in `ROOT/<name>/.git/info/exclude` (append the line if absent). Create the worktree and branch from the default branch.

2. **Detect**, without asking:
   - owner, repo, default branch, visibility: `gh repo view --json nameWithOwner,defaultBranchRef,visibility,sshUrl`. No GitHub remote: tracker is "none".
   - checks: the CI workflow in `.github/workflows/` first (copy its run commands), else `package.json` scripts (`format`, `lint`, `typecheck`, `test`), `pyproject.toml`, `Cargo.toml`, `go.mod`, shell scripts. Follow `HOME_REPO/CODING-STANDARDS.md` for the tool per language.
   - website: a framework or hosting config (`vite.config.*`, `next.config.*`, `astro.config.*`, `wrangler.*`, `netlify.toml`, `vercel.json`) or an `index.html`. Guess the start command and port.
   - existing files: `AGENTS.md`, `CLAUDE.md`, `docs/agents/*`, `GLOSSARY.md`, `docs/adr/`, `.claude/skills/`.

3. **Ask**, in one message, only what is still unknown, each with a recommended answer. Usually:
   - what the repo is for, in one sentence;
   - **production**: does it run somewhere people or other systems rely on (a live site, an app, a service, a scheduled job)? If yes, where, the deploy command and a read-only way to confirm a deploy worked;
   - **staging**: if it has production, does it get a staging copy to check changes on first? Recommend yes (`CODING-STANDARDS.md`, Production and staging). "No" is allowed with a reason, for example "tested locally, low stakes";
   - **who merges**: recommend `owner` ({{OWNER}} merges every pull request). The other choice, `agent after checks pass`, lets agents merge their own pull requests once every check in `verify.md` passes. Offer it only as a deliberate choice: say what it means, and set it only on {{OWNER}}'s explicit yes for this repo;
   - **labels**: may this skill create the five triage labels on GitHub (`triage-labels.md`)? Recommend yes;
   - password-manager item titles it needs (or "none").
   Never ask for something a file already says.

4. **Write**, in the worktree:
   - `docs/agents/issue-tracker.md` from `T/issue-tracker.md` (`{{REPO_SLUG}}` is owner/repo), `triage-labels.md` from `T/triage-labels.md`, `domain.md` from `T/domain.md` (`{{NAME}}` is the repo name). No GitHub remote: write in `issue-tracker.md` that the repo has no tracker yet and skip the labels. Matt Pocock's `/setup-matt-pocock-skills` (bundled) does the same job with more questions; use it instead if {{OWNER}} prefers.
   - **Labels**, if {{OWNER}} said yes: for each row of `triage-labels.md`, `gh label create <label> --force --description "<meaning>"` (`--force` updates a label that exists instead of failing).
   - `docs/agents/verify.md` from `T/verify.md`: `{{CHECKS}}` is the detected commands, one per line. For a website, `{{SITE_NOTE}}` is `T/site-block.md` filled in (start command with `{port}`, port), read by the `verify-site` skill; otherwise the line `No website.` See `HOME_REPO/docs/verification.md`.
   - `docs/agents/repo.md` from `T/repo.md`. Kind is one of site, app, library, tooling, notes. Deploy: the command, then the read-only check that confirms it, or "none". Production and Staging: the addresses, `none`, or for staging `not needed: <reason>`. Merge: `owner`, or `agent after checks pass` only after {{OWNER}}'s explicit yes in this chat.
   - No `AGENTS.md`: create one with a title and the one-sentence purpose. Then append `T/agents-block.md` with `{{NAME}}` filled in, unless the file already points at `docs/agents/`. No `CLAUDE.md`: create it with the single line `@AGENTS.md`.
   - Keep existing files. Add what is missing, show a diff for anything else and change it only on {{OWNER}}'s yes.

5. **Register** in the home repo, on a branch `claude/register-<name>` (skip what exists):
   - add the pointer under `## Other repos` in `AGENTS.md`: `- <name> (<one line>): "ROOT/<name>". Clone from <clone url> if missing.`
   - create `wiki/<name>/index.md` and `wiki/<name>/decisions.md` per `HOME_REPO/wiki/README.md`, filled from what you detected and {{OWNER}}'s answers. `decisions.md` records, with today's date: who merges (and, for agent merge, that {{OWNER}} chose it and why), production and staging, and any other choice from step 3. Add a line to `wiki/index.md` and an entry to `wiki/log.md`.

6. **Dry run** in the worktree: every command under `## Checks`, reporting each exit code; for a site, `verify-site` `launch`, `doctor`, `drive home`, `cleanup` with `--repo <worktree>`; then `HOME_REPO/scripts/repo-check.sh`, keeping only lines for this repo. A failure is reported as a failure, with its output. Never weaken a check to make it pass.

7. **Commit** on both branches (`Set up docs/agents for <name>`, `Register <name>`), and stop. Report in plain words: files written, checks run with results, labels created, what {{OWNER}} decides (merge, push, any skill copies `repo-check` flags as DUPLICATE).

## Skill copies in the repo

If the repo has `.claude/skills/<s>/` and the `home` plugin has a skill with the same name, `repo-check` reports `DUPLICATE`. Removing the copy is a delete, so list it and wait for {{OWNER}}. A copy that was changed for this repo on purpose stays; say so in the repo's `AGENTS.md`.
