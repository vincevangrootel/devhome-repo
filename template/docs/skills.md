# Skills

What the shared skills are and where they come from. When you add, remove or change a skill in `plugins/devhome/skills/`, update this file in the same commit, bump the version in `plugins/devhome/.claude-plugin/plugin.json`, and add its link in `.claude/skills/`. Then run `claude plugin marketplace update devhome && claude plugin update devhome@devhome` on each machine.

Outside the home repo the skills are named `devhome:<skill>`. Inside it they load unprefixed through `.claude/skills`, and the plugin is switched off there so nothing loads twice.

**How it starts**: *auto* means the agent can load it when the task fits. *Slash only* means it runs only when you type the command (`disable-model-invocation: true`).

## Written for this setup

| Skill | What it does | How it starts |
|---|---|---|
| setup-repo | Onboards or repairs a repo: clone, `docs/agents/` (issue tracker, labels, domain, verify, repo facts with merge and staging choices), GitHub labels, pointer block, wiki folder, `.worktrees` exclude, dry run of its checks. Branches only, never pushes. | slash only, from the home repo: `/setup-repo <name or URL>` |
| wrap-up | Ends a session: decisions, wiki, git cleanup, issues for loose ends, unproven claims, skills, memory, loose ends. Shows one plan in groups A to F, acts only on approved groups. | slash only: `/wrap-up` in the home repo, `/devhome:wrap-up` elsewhere |
| verify-site | Proves a website change in the running site: launches it, drives its pages in WebKit at two phone sizes and desktop, saves screenshots, reports PROVED or FAILED; `drive --url` checks the deployed site. Each repo describes itself in `docs/agents/verify.md`. Based on pstack's `create-verification-skill`. | auto, or "verify the site" |
| repo-check | Runs `scripts/repo-check.sh`: a read-only drift check of every pointed repo and the devhome plugin. | auto, or "check the repos" |
| vet-before-use | Security check before installing a third-party repo, skill, plugin or MCP server: provenance, dependencies, everything that leaves the machine, red flags. Same report and score every time. `update-skills.sh` reviews use it. MIT, by the kit's author. | auto, or "vet <url>" |

## Starter skills

A small set of open-source skills ships inside the devhome plugin, so you can start working right away without installing anything else. They are copies, all MIT; license texts are in `plugins/devhome/THIRD-PARTY-LICENSES.md`. `plugins/devhome/skills.sources.json` lists, per set, which skills are bundled and which commit was last fetched.

| Set | Author | Source | Starter skills |
|---|---|---|---|
| superpowers | Jesse Vincent | [obra/superpowers](https://github.com/obra/superpowers) | `verification-before-completion` (evidence before any "done"), `receiving-code-review`, `systematic-debugging`, `brainstorming`, `writing-plans`, `writing-skills` (write a skill test-first: watch an agent fail without it, then check it works with it) |
| mattpocock-skills | Matt Pocock | [mattpocock/skills](https://github.com/mattpocock/skills) | `tdd`, `setup-matt-pocock-skills`, `triage`, `grill-with-docs`, `domain-modeling` (glossary and ADRs), `grilling`, `codebase-design` |
| pstack | Lauren Tan ("poteto") | [cursor/plugins, pstack](https://github.com/cursor/plugins/tree/main/pstack) | `principle-boundary-discipline`, `principle-make-operations-idempotent`, `principle-test-behavior-not-implementation`, `principle-type-system-discipline` (read per `CODING-STANDARDS.md`), `typescript-best-practices` |

Copies are never edited: an update replaces them with the upstream text.

**Why these.** They are the ones the rest of the setup leans on: verification and code review (`docs/verification.md`), issues and labels (`docs/issues.md`), glossaries per repo, test-first work, and the code principles. `grilling` and `codebase-design` are in because `grill-with-docs`, `triage` and `tdd` call them. `writing-plans` is in because `brainstorming` ends by calling it. `writing-skills` is in so skills you write yourself get tested, not just written (see Reviewing skills below).

**What needs the full plugin.** Some starter skills mention skills that are not bundled:

- `writing-plans` hands the plan to `executing-plans` or `subagent-driven-development`; `systematic-debugging` points to `test-driven-development`. Those come with the full superpowers plugin. Without it, follow the plan step by step yourself, and use Matt's `tdd` for test-first work.
- `setup-matt-pocock-skills` mentions `wayfinder`, `to-spec`, `to-tickets` and `improve-codebase-architecture`. They come with the full mattpocock-skills plugin; the issue and label files it writes work without them.
- superpowers skills name their siblings as `superpowers:<skill>`. Inside the devhome plugin the same skill is `devhome:<skill>`; the agent finds it by its name.
- `brainstorming` can open a local page to show sketches. That page loads the superpowers logo from primeradiant.com unless `SUPERPOWERS_DISABLE_TELEMETRY=1` (or `DISABLE_TELEMETRY=1`) is set.

## The full plugins

The three sets are much larger than the starter: superpowers has about 15 skills, Matt's about 30, pstack about 60. Install the ones you want as their own plugins; they update themselves from their authors.

```sh
claude plugin marketplace add obra/superpowers && claude plugin install superpowers@superpowers-dev
claude plugin install mattpocock-skills@claude-plugins-official
claude plugin marketplace add cursor/plugins && claude plugin install pstack@cursor-plugins
```

Vet a plugin before installing it (the `vet-before-use` skill).

**When you install one, remove its starter copies** from `plugins/devhome/skills/`, on a branch, so the same skill does not load twice: delete the folders the set lists in `skills.sources.json`, empty that set's `skills` list, remove their links in `.claude/skills`, update the table above, bump the plugin version and commit. `scripts/repo-check.sh` reports a starter copy left behind as `DUPLICATE devhome/<skill>`.

**Same name in two plugins.** Plugin skills are named after their plugin (`pstack:tdd`, `mattpocock-skills:tdd`), so nothing collides. The full pstack and Matt sets share two names, `tdd` and `teach`, and superpowers has a third test-first skill, `test-driven-development`. When more than one is installed, pick the one you prefer for each and write it in the home `AGENTS.md` (under Skills, for example "Test-first work: `mattpocock-skills:tdd`"). You can then disable the skills you do not use.

## Reviewing skills

One check per kind of skill:

- **A skill you write or change**: use `writing-skills`. It tests a skill like code: give a subagent the task without the skill and note what goes wrong, write the skill, run the task again and check the agent now gets it right. A skill that was never tested this way is a draft.
- **A third-party skill, plugin or MCP server, before you install it**: `vet-before-use`.
- **Starter skill updates**: `scripts/update-skills.sh` shows every change and its risky lines, and applies nothing without your yes (below).

## Updating the starter skills

The starter skills are not pinned: the goal is the latest version, checked by a person before it lands.

1. `sh scripts/update-skills.sh` fetches the latest version of exactly the starter skills into a temporary folder and prints, per skill, what is new, changed or removed, the added lines that run code, reach the network or touch secrets, and the path of the full diff. It writes nothing.
2. The agent reads that review, looks at every flagged line and every new or changed script, and reports in plain words what changed and anything risky: scripts that download or run code, network calls, instructions to send data somewhere, to hide things from the user, or to skip checks.
3. **We strongly recommend you double-check too**: skim the diff, open new scripts. The agent's review is a first pass, not a guarantee.
4. Only after your yes: `sh scripts/update-skills.sh --apply <folder>`, with the folder from step 1, so exactly what was reviewed lands. Then update this file if skills were added or removed, bump the plugin version, and commit on a branch.

If a set's license is no longer MIT, the script stops: decide with the user before going on.

## Referenced, not included

Good skills that are not bundled. Install one only if you need it, and vet it first (`CODING-STANDARDS.md`, Dependencies).

| Skill | What it does | Where |
|---|---|---|
| impeccable | Design vocabulary for frontend work: critique, audit, polish, harden, typeset and more, against a product and design brief. Apache-2.0. | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) |
| hallmark | Designs new websites and pages that look designed, not generated, with themes and a slop linter. MIT. | [Nutlope/hallmark](https://github.com/Nutlope/hallmark) |
| make-interfaces-feel-better | Small details that make a UI feel finished: corner radii, optical alignment, shadows, motion, type, icons. MIT. | [jakubkrehel/make-interfaces-feel-better](https://github.com/jakubkrehel/make-interfaces-feel-better) |
| security-audit | Turns the agent into a security auditor, by Cloudflare: a diff review of one change (one agent), a full audit of a codebase with an independent second check of every finding, or a deeper six-phase audit. Works in Claude Code, Codex, Copilot and others. MIT. | [cloudflare/security-audit-skill](https://github.com/cloudflare/security-audit-skill) |

**security-audit, before you install it.** A full audit is costly: its README puts a medium repository at 1 to 2.5 hours and $17 to $51 in model use, and the six-phase audit at 120 to 150 agents. A diff review is one agent. The skill reads code you may not trust, with an agent that can run commands as you, so Cloudflare expects you to run audits in a throwaway container or VM (its `containers/README.md`). Install it the way its README says: copy the skill folder into your agent's skills folder (`~/.claude/skills/` for Claude Code), do not link it, and update by pulling and copying again; `update-skills.sh` does not manage it. It asks before it starts agents and before any network request (advisories from OSV, public package registries).

`unslop`, `bro`, `ketchup` and `blast-radius` are design and review helpers too; they come with the full pstack plugin.

Before installing any other third-party plugin, skill or MCP server, check who maintains it, what it runs, and what it can reach (`CODING-STANDARDS.md`, Dependencies).
