# Set up a home repo

Instructions for the agent. The user pointed you here to get a home repo like the one in `template/`. Follow these steps in order. Steps 1 to 4 follow Matt Pocock's setup prompt in [The Home Repo Pattern](https://www.aihero.dev/the-home-repo-pattern); read that article if you can reach it.

## Ground rules

- Look facts up yourself (use subagents for wide searches). Bring the user only decisions.
- Ask decisions in numbered rounds, each with a recommended answer, phrased so "yes" accepts it.
- **Read-only until the user approves the plan in step 3.**
- Leave `.env` and other secret files unread.
- Never push, delete, or make anything public. Removing copies from child repos happens on a new local branch in each child repo, and the user pushes.
- **Explain as you go.** The user should understand their setup when you finish, not just have it. Each time you create a piece, say in one or two plain sentences what it is and why it is there. `template/docs/how-it-works.md` is the script for this.
- Write plainly: short sentences, no padding.

## Get the template

If this repo is not on disk yet, clone it to a temporary folder:

```sh
git clone --depth 1 https://github.com/vincevangrootel/devhome-repo.git "${TMPDIR:-/tmp}/devhome-repo"
```

`KIT` below is that folder. Read `KIT/README.md` and `KIT/template/docs/how-it-works.md` before you start.

## Step 0. Explain what is about to happen

Before any question, tell the user in a short message:

- what a home repo is (the first section of `how-it-works.md`, in your own words, with credit to Matt Pocock);
- what they will get (the table in `how-it-works.md`, shortened to one line per piece);
- the steps ahead: you look around read-only, ask a few questions, show a plan, and change nothing until they say yes;
- that nothing is pushed, deleted or made public without them.

## Step 1. Inventory the repos, then round one

Find every git repo under the user's home folder (skip `node_modules`, `.cache`, `Library`, vendor and dependency folders). For each: path, remote URL, visibility (`gh repo view --json visibility` when on GitHub), last commit date.

Then ask round one:

1. **Repos root**: where clones live. Recommend the folder that already holds most of them, or `~/repos`. One flat folder, one clone per repo, named like the remote.
2. **Home repo name and place**: recommend `home`, as a sibling of the repos root (for example `~/repos` and `~/home`), not inside it.
3. **Which repos get a pointer**: recommend every repo with a commit in the last six months; list the rest so the user can add them.
4. **Your name**, as agents should call you in rules ("Ask Sam before..."). Recommend the first name from `git config user.name`.
5. **Third-party skill plugins** (Claude Code): recommend installing all three, Matt Pocock's `mattpocock-skills`, Jesse Vincent's `superpowers` and Lauren Tan's (poteto's) `pstack`. Their core skills ship pinned inside the home plugin either way; the plugins add the rest. Say in one line what each brings (`template/docs/skills.md`, Installed plugins).
6. **Who uses it**: personal (recommended) or a team. A team home repo keeps personal notes out of the wiki.

## Step 2. Inventory the shared material

Across the chosen repos and the user-level folders (`~/.claude/skills`, `~/.claude/CLAUDE.md`, `~/.codex`, and so on), list every skill, `AGENTS.md`, `CLAUDE.md` and agent-facing doc. Put each in exactly one bucket:

- **shared**: useful in more than one repo. Moves to `plugins/home/skills/` (skills) or the home repo root (docs).
- **duplicate**: the same skill or doc in several places. One copy moves; the others are removed later.
- **repo-specific**: true of one repo only. Stays.
- **installed**: comes from a plugin or package. Stays installed, never copied. A plain copy of a skill the home plugin already ships (`template/plugins/home/skills/`) is a duplicate.

## Step 3. Agree the plan

Show the user, in one message:

- a table: item, where it is now, where it goes;
- the draft `AGENTS.md` for the home repo: `template/AGENTS.md` with the placeholders filled and one pointer per chosen repo under `## Other repos`;
- anything in their existing rules files that clashes with `template/GUARDRAILS.md`, `template/CODING-STANDARDS.md` or `template/docs/git-workflow.md`, with a recommendation (their rule usually wins; keep it and say so).

Settle open items in more rounds. **Stop here until the user says yes.**

## Step 4. Apply

Tell the user what each piece is as you create it (ground rules, "Explain as you go").

1. **Create the home repo** at the agreed place: copy everything in `KIT/template/` (hidden files too) and run `git init -b main`.
2. **Fill the placeholders** in every copied file:

   | Placeholder | Value |
   |---|---|
   | `{{OWNER}}` | the user's name from round one |
   | `{{HOME}}` | absolute path of the home repo |
   | `{{HOME_NAME}}` | its folder name |
   | `{{REPOS}}` | absolute path of the repos root |

   Then `grep -rn '{{OWNER}}\|{{HOME}}\|{{HOME_NAME}}\|{{REPOS}}' .` must print nothing. Other `{{...}}` fields inside `plugins/home/skills/setup-repo/` (`{{NAME}}`, `{{CHECKS}}` and so on) are filled later by that skill, per repo; leave them. `.github/workflows/` uses GitHub's own `${{ }}`; leave it.
3. **Write the pointers** under `## Other repos` in `AGENTS.md`, one line each, in Matt's format:
   `- <name> (<what it is, a few words>): "<REPOS>/<name>". Clone from <clone url> if missing.`
   Quote paths. Add a hint when a repo needs one ("Read its docs/build-brief.md first."). A repo with no remote gets `No remote yet.` in place of the clone sentence.
4. **Move the shared material** from the step 3 table: skills into `plugins/home/skills/<name>/` with their folders intact, one row each in `docs/skills.md` with where it came from.
5. **Link plugin skills** so they load inside the home repo too (the plugin is switched off there so nothing loads twice):
   ```sh
   cd .claude/skills && for d in ../../plugins/home/skills/*/; do s=$(basename "$d"); [ -e "$s" ] || ln -s "../../plugins/home/skills/$s" "$s"; done
   ```
   Safe to run again; do the same whenever a skill is added later.
6. **Start the wiki** with the home repo's own folder, `wiki/<HOME_NAME>/index.md` and `decisions.md`, in the format of `wiki/README.md`. Log every decision from rounds one to three (repos root, name, which repos, plugins, any rule the user changed) with today's date and "Source: setup chat". Add its line to `wiki/index.md` and a first entry to `wiki/log.md`.
7. **Make scripts executable**: `chmod +x .claude/hooks/block-dangerous-git.sh scripts/*.sh`.
8. **Commit** in the home repo: `Set up home repo`.
9. **Install the plugins** for the user, once per machine (Claude Code). Show each command before running it:
   ```sh
   claude plugin marketplace add "<HOME>"
   claude plugin install home@home
   ```
   And the ones agreed in round one:
   ```sh
   claude plugin install mattpocock-skills@claude-plugins-official
   claude plugin marketplace add obra/superpowers && claude plugin install superpowers@superpowers-dev
   claude plugin marketplace add cursor/plugins && claude plugin install pstack@cursor-plugins
   ```
   If a command fails, report it and go on; the pinned copies in the home plugin still work.
10. **Remove moved copies** from child repos only on a new local branch per repo (`home/remove-shared-copies`), one commit each. The user reviews and pushes. A copy git does not track (`git status` shows it as `??`) cannot be removed on a branch: list it in the report and leave deleting it to the user.
11. **Onboard each repo**: tell the user to start a new session in the home repo and run `/home:setup-repo <name>` per repo (it needs the plugin from step 9, so it works only in a new session). It writes `docs/agents/` (with Matt's `/setup-matt-pocock-skills` for the tracker files), the verification config, the wiki folder and the pointer block, and dry-runs the repo's checks. Suggest starting with the most active repo.

## Step 5. Prove it

1. Run `sh scripts/repo-check.test.sh` (must print `ok`) and `sh scripts/repo-check.sh` (lists repos not yet onboarded; that is expected before step 4.11).
2. Run `sh scripts/guard.test.sh` (must print `ok`): the git guard blocks force-push and friends, allows normal commands, and lets one approved command through.
3. Ask the user to start a fresh session in the home repo and try: open a pointed repo (the agent should find it by its pointer and read its `AGENTS.md` first), and name a repo whose folder is missing (it should clone it to the stated path).

## Step 6. Hand over and walk through

End with one message:

1. **What was created and moved**, and what each check in step 5 printed.
2. **The tour**: `docs/how-it-works.md`, in short: the pieces table, then the "Day to day" table, so the user knows what to say for each job. Point out the three rules that matter most: they decide merges (`docs/git-workflow.md`), nothing counts as done without proof (`docs/verification.md`), and `/home:wrap-up` ends a session.
3. **What is left for them**: push the home repo to a **private** remote, review the child-repo branches, onboard the remaining repos with `/home:setup-repo`, and read `GUARDRAILS.md` and `CODING-STANDARDS.md` once to make them their own.
