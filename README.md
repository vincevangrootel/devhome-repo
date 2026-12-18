# home-repo-starter

A starter kit for a **home repo**: one private git repo you always start your coding agent in. It holds your rules, your shared skills and one pointer to each of your other repos. The agent works across all of them from there.

You do not copy files by hand. You point your agent at this repo and it sets one up for you.

## Credit

The pattern is **Matt Pocock's**. Read his work first, it explains the why far better than this README:

- Article: [The Home Repo Pattern](https://www.aihero.dev/the-home-repo-pattern) (AI Hero)
- Video: [The Home Repo](https://www.youtube.com/watch?v=hWe-j78vNpc)
- Skills: [mattpocock/skills](https://github.com/mattpocock/skills) (MIT). This kit uses them, it does not copy them.

This repo is an abstracted version of one person's working setup built on that pattern, after a few weeks of daily use with Claude Code across about twenty repos. It adds a few things that setup found it needed. Everything specific to that setup (its hosts, agents, private tools and repos) has been taken out.

## Quick start

Open your agent (Claude Code works best; see [Other agents](#other-agents)) in the folder that holds your repos and say:

```
Read https://github.com/vincevangrootel/home-repo-starter and set up a home repo for me by following its SETUP.md.
```

The agent will:

1. ask you a few questions in one round (where repos live, what to call the home repo, your name),
2. list your repos and existing skills and agent docs, read-only,
3. show you a plan (which repos get pointers, what moves where) and wait for your yes,
4. create the home repo from `template/`, install its git guard and its skills plugin, and commit.

It never pushes, deletes or makes anything public without asking you. Pushing the home repo is your call.

## What you get

```
my-home/                      private; start every agent session here
├── AGENTS.md                 house rules + one pointer per repo
├── CLAUDE.md                 @AGENTS.md
├── GUARDRAILS.md             actions that need your explicit yes
├── CODING-STANDARDS.md       one set of rules for every repo you own
├── GLOSSARY.md               your own words, so agents use them
├── .claude/
│   ├── settings.json         git guard hook, plugin switched off here (it loads via links)
│   ├── hooks/block-dangerous-git.sh
│   └── skills/               one link per plugin skill
├── .claude-plugin/marketplace.json
├── .github/workflows/ci.yml  shellcheck + repo-check self-test
├── plugins/home/             your shared skills, as one plugin installed once per machine
│   └── skills/
│       ├── setup-repo/       onboard or repair a repo
│       └── wrap-up/          end a session cleanly
├── docs/
│   ├── adr/                  decisions that span repos
│   └── skills.md             what each skill does
├── wiki/                     per repo: where we left off, and why it is this way
└── scripts/repo-check.sh     read-only drift check across all your repos
```

Each of your other repos keeps its own code, `AGENTS.md`, history and issues, plus five small files in `docs/agents/` that the shared skills read at run time.

## What it adds to Matt's pattern

Matt's article describes the home repo and gives a setup prompt. His skills cover issue trackers, triage labels, glossaries, ADRs, grilling, TDD and more. This kit keeps all of that and adds what the source setup needed after real use:

| Addition | Why |
|---|---|
| **Shared skills as one plugin** (`plugins/home`) | Skills in a home repo's `.claude/skills/` only load in sessions started there. A plugin installed once per machine loads in every repo and every worktree, and stays versioned in git. Matt calls `~/.claude/skills` a stopgap; this is one way past it. |
| **`GUARDRAILS.md` + a git hook** | Agents get a short list of actions that need your yes (delete, push to main, make public, spend money...). The hook, based on Matt's `git-guardrails-claude-code`, blocks force-push, hard reset and friends, and lets one approved command through. |
| **`CODING-STANDARDS.md`** | Matt calls coding standards the first doc worth sharing. This is a starting set: smallest change, no hidden errors, CI on every repo with code, "done means verified". |
| **`docs/agents/verify.md` and `repo.md`** | Next to Matt's `issue-tracker.md`, `triage-labels.md` and `domain.md`: how to prove a change in this repo, and its facts (kind, deploy, production, staging). |
| **`/setup-repo`** | Onboards a repo in one go: clone, `docs/agents/`, pointer, wiki folder, `.worktrees` exclude, dry run of its checks. |
| **`scripts/repo-check.sh`** | Read-only report of drift: missing config, missing pointers, copied skills, code without CI, production without staging, stale plugin install. |
| **`wiki/`** | One folder per repo: `index.md` (where we left off) and `decisions.md` (what you decided and what you rejected), so the next session does not reopen settled questions. |
| **`/wrap-up`** | Ends a session: logs decisions, updates the wiki, drafts issues for unfinished work, lists cleanup and unproven claims, then acts only on what you approve. |

## Other agents

`AGENTS.md`, the guardrails, the standards, `docs/agents/` and the wiki are plain Markdown and work with any agent that reads `AGENTS.md` (Codex, Copilot, Gemini CLI, Cursor and others). The plugin, the hook and the `/` commands are Claude Code features. With another agent, point it at the skill files directly (`plugins/home/skills/<name>/SKILL.md`) and install Matt's skills the way [his README](https://github.com/mattpocock/skills) describes for that agent.

## Requirements

- git, and the `gh` CLI if your repos are on GitHub
- `jq` (the git guard hook reads its input with it)
- Claude Code for the plugin and hook; any agent for the rest
- Recommended: Matt's skills, `claude plugin install mattpocock-skills@claude-plugins-official`

## Updating

This kit has no update channel into your home repo, on purpose: once set up, the home repo is yours. To pull in a later change, ask your agent to compare your home repo with this repo's `template/` and propose the differences.

## License

MIT, see `LICENSE`.
