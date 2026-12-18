# Skills

What the shared skills are and where they come from. When you add, remove or change a skill in `plugins/home/skills/`, update this file in the same commit, bump the version in `plugins/home/.claude-plugin/plugin.json`, and add its link in `.claude/skills/`. Then run `claude plugin marketplace update home && claude plugin update home@home` on each machine.

Outside the home repo the skills are named `home:<skill>`. Inside it they load unprefixed through `.claude/skills`, and the plugin is switched off there so nothing loads twice.

**How it starts**: *auto* means the agent can load it when the task fits. *Slash only* means it runs only when you type the command (`disable-model-invocation: true`).

## Written for this setup

| Skill | What it does | How it starts |
|---|---|---|
| setup-repo | Onboards or repairs a repo: clone, `docs/agents/` (issue tracker, labels, domain, verify, repo facts with merge and staging choices), GitHub labels, pointer block, wiki folder, `.worktrees` exclude, dry run of its checks. Branches only, never pushes. | slash only: `/home:setup-repo <name or URL>` |
| wrap-up | Ends a session: decisions, wiki, git cleanup, issues for loose ends, unproven claims, skills, memory, loose ends. Shows one plan in groups A to F, acts only on approved groups. | slash only: `/home:wrap-up` |
| verify-site | Proves a website change in the running site: launches it, drives its pages in WebKit at two phone sizes and desktop, saves screenshots, reports PROVED or FAILED; `drive --url` checks the deployed site. Each repo describes itself in `docs/agents/verify.md`. Based on pstack's `create-verification-skill`. | auto, or "verify the site" |
| repo-check | Runs `scripts/repo-check.sh`: a read-only drift check of every pointed repo and the home plugin. | auto, or "check the repos" |
| vet-before-use | Security check before installing a third-party repo, skill, plugin or MCP server: provenance, dependencies, everything that leaves the machine, red flags. Same report and score every time. `update-skills.sh` reviews use it. MIT, by the kit's author. | auto, or "vet <url>" |

## Bundled skill sets

Three full skill sets ship inside the home plugin, so every repo and every machine gets them without installing anything else. They are copies of open-source work, all MIT; license texts are in `plugins/home/THIRD-PARTY-LICENSES.md`. `plugins/home/skills.sources.json` records where each set comes from and which commit was last fetched.

| Set | Author | Source | What it brings |
|---|---|---|---|
| superpowers | Jesse Vincent | [obra/superpowers](https://github.com/obra/superpowers) | A way of working: `brainstorming`, `writing-plans`, `executing-plans`, `systematic-debugging`, `test-driven-development`, `verification-before-completion` (evidence before any "done"), `receiving-code-review`, `requesting-code-review`, `using-git-worktrees`, `subagent-driven-development`. |
| mattpocock-skills | Matt Pocock | [mattpocock/skills](https://github.com/mattpocock/skills) (engineering, productivity, misc) | Issues and domain: `setup-matt-pocock-skills`, `triage`, `to-spec`, `to-tickets`, `wayfinder`, `grill-with-docs` and `domain-modeling` (glossary and ADRs), `tdd`, `diagnosing-bugs`, `code-review`, `grilling`, `handoff`, `writing-for-agents`. |
| pstack | Lauren Tan ("poteto") | [cursor/plugins, pstack](https://github.com/cursor/plugins/tree/main/pstack) | Principles for code (`principle-*`, read per `CODING-STANDARDS.md`), `typescript-best-practices`, `poteto-mode`, `blast-radius`, `ketchup`, `bro`, `unslop`, `create-verification-skill`, `interrogate`, `reflect`. |

Renamed because two sets use the same name (Matt's keeps the plain name): pstack's `tdd` is `pstack-tdd`, pstack's `teach` is `pstack-teach`. pstack's own `poteto-help` still says `/tdd` and `/teach`; inside this setup those open Matt's versions.

### Updating the sets

The sets are not pinned: the goal is the latest version, checked by a person before it lands.

1. `sh scripts/update-skills.sh` fetches the latest of each set into a temporary folder and prints, per skill, what is new, changed or removed, the added lines that run code, reach the network or touch secrets, and the path of the full diff. It writes nothing.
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

`unslop`, `bro`, `ketchup` and `blast-radius` are design and review helpers too; they come inside pstack above.

Before installing any other third-party plugin, skill or MCP server, check who maintains it, what it runs, and what it can reach (`CODING-STANDARDS.md`, Dependencies).
