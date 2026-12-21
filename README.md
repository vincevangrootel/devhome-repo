# devhome-repo

A starter kit for a **home repo**: one private git repo you always start your coding agent in. It holds your rules, your shared skills and one pointer to each of your other repos. The agent works across all of them from there, one worktree and branch per task, and you decide what gets merged.

You don't copy files by hand. Point your agent at this repo; it sets one up for you and explains each piece as it goes.

## Credit

The pattern is **Matt Pocock's**. Read his work first, it explains the why better than this README:

- Article: [The Home Repo Pattern](https://www.aihero.dev/the-home-repo-pattern) (AI Hero)
- Video: [The Home Repo](https://www.youtube.com/watch?v=hWe-j78vNpc)
- Skills: [mattpocock/skills](https://github.com/mattpocock/skills)

Also built on. A few starter skills from each ship in the devhome plugin (all MIT, licenses in `template/plugins/devhome/THIRD-PARTY-LICENSES.md`); setup offers the full sets as their own plugins:

- [mattpocock/skills](https://github.com/mattpocock/skills) by Matt Pocock: issues, triage, specs, glossary and ADRs, `tdd`.
- [superpowers](https://github.com/obra/superpowers) by Jesse Vincent: brainstorming, plans, debugging, verification before completion, code review, writing and testing skills.
- [pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan ("poteto"): the engineering principles and TypeScript rules; `verify-site` is based on its verification-skill approach.

During setup your agent fetches the latest version of each set, shows you what it would add and anything risky in it, and applies it only after your yes.
- The wiki follows Andrej Karpathy's LLM wiki pattern and the [Open Knowledge Format](https://github.com/open-knowledge-format/open-knowledge-format); staged work follows Jake Van Clief's [Interpretable Context Methodology](https://github.com/RinDig/Interpretable-Context-Methodology) (ICM, [paper](https://arxiv.org/abs/2603.16021)).

This repo is an abstracted version of one person's working setup on that pattern, after several weeks of daily use with Claude Code across about twenty repos. Everything specific to that setup (its hosts, agents, private tools and repos) has been taken out.

## Quick start

Open your agent (Claude Code works best; see [Other agents](#other-agents)) in the folder that holds your repos and say:

```
Read https://github.com/vincevangrootel/devhome-repo and set up a home repo for me by following its SETUP.md.
```

If you cloned this repo earlier, paste this instead, so your agent does not follow an old copy:

```text
Run git pull in <path to your clone>. Only after that, read its SETUP.md from the top and set up a home repo for me.
```

The agent will:

1. explain what a home repo is and what you'll get,
2. list your repos, skills and agent docs, read-only, and ask a few questions in one round,
3. show a plan (which repos get pointers, what moves where) and wait for your yes,
4. create the home repo from `template/`, explaining each piece, record your choices in its wiki, install the plugins and commit,
5. run its self-tests, then walk you through how to use it day to day.

It never pushes, deletes or makes anything public without asking you. Pushing the home repo (to a private remote) is your call.

## What you get

```
my-home/                       private; start every agent session here
├── AGENTS.md                  house rules + one pointer per repo
├── CLAUDE.md                  @AGENTS.md
├── GUARDRAILS.md              what needs your explicit yes
├── CODING-STANDARDS.md        one bar for every repo you own
├── GLOSSARY.md                your words, so agents use them
├── .claude/
│   ├── settings.json          git guard on; devhome plugin off here (it loads via links)
│   └── skills/                one link per plugin skill
├── .claude-plugin/marketplace.json
├── .github/workflows/ci.yml   shellcheck + self-tests
├── plugins/devhome/              shared skills, one plugin installed once per machine
│   ├── THIRD-PARTY-LICENSES.md
│   ├── hooks/                 the git guard, active in every repo
│   ├── skills.sources.json    which starter skills come from which set, last fetch
│   └── skills/
│       ├── setup-repo/        onboard or repair a repo
│       ├── wrap-up/           end a session cleanly
│       ├── verify-site/       prove a website change in a real browser engine
│       ├── repo-check/        run the drift check
│       ├── vet-before-use/    security check before installing anything third-party
│       └── ...                starter skills from superpowers, Matt Pocock's skills, pstack
├── docs/
│   ├── how-it-works.md        the tour: every piece and why, day-to-day commands
│   ├── git-workflow.md        branch, review, merge, check, delete
│   ├── verification.md        how a change is proven
│   ├── issues.md              issues as flow: open, work, close fast
│   ├── skills.md              what each skill does, where it came from, how to update
│   ├── memory.md              what goes in agent memory, what in the wiki
│   ├── plan.md                plan and open decisions
│   └── adr/                   decisions that span repos
├── wiki/                      per repo: where we left off, and why it is this way
└── scripts/
    ├── repo-check.sh          read-only drift check across all repos
    ├── update-skills.sh       fetch the latest starter skills, review, apply on yes
    ├── repo-check.test.sh, update-skills.test.sh
    └── guard.test.sh
```

Each of your other repos keeps its own code, `AGENTS.md`, history and issues, plus five small files in `docs/agents/` that the shared skills read at run time.

## The approach, in six parts

**1. Home and pointers** (Matt's pattern). Start every session in the home repo. `AGENTS.md` has one line per repo: name, what it is, local path, where to clone it from. Missing repo? The agent clones it there.

**2. Branch, merge, clean up** (`docs/git-workflow.md`). One task, one worktree inside the repo's clone (`.worktrees/<branch>`), one branch. The agent proves the change and opens a pull request. **You decide merges**, and the agent doesn't nudge. Per repo you can deliberately let agents merge once every check passes; that choice is written in the repo's `docs/agents/repo.md` and its wiki decisions. Before any cleanup it checks on GitHub that the merge really landed (`gh pr view --json state`), then deletes the merged branch and its worktree itself, with `-d` and no force, so git refuses anything unmerged. That deletion is the one standing exception in `GUARDRAILS.md`. Every other delete waits for your yes. A git hook blocks force-push, hard reset and friends; one approved command can pass.

**3. Verification** (`docs/verification.md`). Done means verified: fresh proof in the same session, red before green, the whole suite, UI on the real surface. Each repo's `docs/agents/verify.md` lists the exact checks CI runs. Websites are proven with `verify-site`, which drives the pages in WebKit at two phone sizes and desktop, blocks every outside host, saves screenshots and reports PROVED or FAILED, locally or against the deployed URL.

**4. The wiki** (`wiki/README.md`). One folder per repo: `index.md` (status, where we left off, what's open) and `decisions.md` (what you decided, why, and what you rejected, with a "decided, don't reopen" list). It links to the repo's own files and doesn't copy them. Pages follow OKF v0.3 headers with a human review state. Work that runs in stages uses ICM: numbered stage folders, a short contract per stage, and outputs you can edit between stages.

**5. Issues** (`docs/issues.md`). Questions, bugs and things to build are issues with Matt's five triage labels, created per repo by `/setup-repo` (run from the home repo). They flow: few open, closed fast with a comment, closed by the pull request that finishes them.

**6. Wrap-up** (`/wrap-up` in the home repo, `/devhome:wrap-up` in any other repo). Ends a session: finds decisions not logged, wiki lines out of date, branches to clean, unfinished work (drafted as issues), claims without proof, skill changes not recorded, lessons not saved and work still running. It shows one plan in groups A to F and acts only on the groups you approve.

## What it adds to Matt's pattern

| Addition | Why |
|---|---|
| Shared skills as one plugin | Skills in `.claude/skills/` only load where the session started. A plugin installed once per machine loads in every repo and worktree, and stays versioned in git. |
| Starter skills, updated on review | About 20 skills from this kit, superpowers, pstack and Matt's skills, so you can work from the first session. Updates are fetched, reviewed for risk and applied only on your yes. The full sets install as their own plugins, and their starter copies then come out. |
| Guardrails + git hook | A short list of actions that need your yes, enforced where it matters. |
| Git workflow with self-cleanup | Parallel agents without collisions, and no rot from old branches. |
| Verification set-up | Rule, habit, per-repo checks and a website driver, in one system. |
| `docs/agents/verify.md`, `repo.md` | Next to Matt's issue tracker, labels and domain files: how to prove a change here, and the repo's facts (who merges, deploy, production, staging). |
| `/setup-repo`, `repo-check.sh` | Onboarding in one command, and a report of drift across all repos. |
| Wiki + `/wrap-up` | Sessions end with decisions and next steps written down, so the next one starts cold. |

## Other agents

`AGENTS.md`, the guardrails, the standards, the docs, `docs/agents/` and the wiki are plain Markdown and work with any agent that reads `AGENTS.md` (Codex, Copilot, Gemini CLI, Cursor and others). The plugin, the hook and the `/` commands are Claude Code features. Codex, Gemini CLI and GitHub Copilot get the same skills by linking them into `~/.agents/skills/`, and the same git guard as a hook of their own: `template/docs/other-agents.md` has the commands and configs, and a safe test that proves the guard works. Setup asks which agents you use and sets them up too.

## Requirements

- git, and the `gh` CLI if your repos are on GitHub
- `jq` (the git guard, repo-check and update-skills use it)
- Node 18+ for `verify-site` (Playwright and WebKit install once into `~/.cache/verify-site/` on first use)
- Claude Code for the plugin and hook; any agent for the rest

## Updating

There's no update channel into your home repo, on purpose: once it's set up, it's yours. To pull in a later change, ask your agent to compare your home repo with this repo's `template/` and propose the differences.

## Contributing

`sh test.sh` runs the setup on a throwaway folder and checks the result (placeholders, JSON, skills, licenses, links, git guard, repo-check, update-skills). CI runs it with shellcheck. Changes go through a pull request.

## License

MIT, see `LICENSE`. The starter skills keep their own MIT licenses (`template/plugins/devhome/THIRD-PARTY-LICENSES.md`).
