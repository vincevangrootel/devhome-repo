# Skills

What every shared skill does. When you add, remove or change a skill in `plugins/home/skills/`, update its row here in the same commit, bump the version in `plugins/home/.claude-plugin/plugin.json`, and add its link in `.claude/skills/`. Then run `claude plugin marketplace update home && claude plugin update home@home` on each machine.

Outside the home repo the skills are named `home:<skill>`. Inside it they load unprefixed through `.claude/skills`, and the plugin is switched off there so nothing loads twice.

**How it starts**: *auto* means the agent can load it when the task fits. *Slash only* means it runs only when you type the command (`disable-model-invocation: true`); the principles are slash only upstream, and `CODING-STANDARDS.md` tells agents to read them.

## Shared skills (`plugins/home/skills/`)

### Written for this setup

| Skill | What it does | How it starts |
|---|---|---|
| setup-repo | Onboards or repairs a repo: clone, `docs/agents/` (issue tracker, labels, domain, verify, repo facts), pointer block, wiki folder, `.worktrees` exclude, dry run of its checks. Branches only, never pushes. | slash only: `/home:setup-repo <name or URL>` |
| wrap-up | Ends a session: decisions, wiki, git cleanup, draft issues, unproven claims, skills, memory, loose ends. Shows one plan in groups A to F, acts only on approved groups. | slash only: `/home:wrap-up` |
| verify-site | Proves a website change in the running site: launches it, drives its pages in WebKit at two phone sizes and desktop, saves screenshots, reports PROVED or FAILED; `drive --url` checks the deployed site. Each repo describes itself in `docs/agents/verify.md`. Based on pstack's `create-verification-skill`. | auto, or "verify the site" |

### Plain copies of third-party skills

Pinned here so every repo and every machine gets the same version, even where the full plugin is not installed. Licenses: `plugins/home/THIRD-PARTY-LICENSES.md`. Each `SKILL.md` names its source and pin in its `source:` line. To move a pin: read the new upstream version, copy it over, bump the plugin version.

| Skill | What it does | How it starts | Source |
|---|---|---|---|
| verification-before-completion | Evidence before any "done": run the check, read the output, then claim. | auto | superpowers (Jesse Vincent) |
| receiving-code-review | Handle review feedback: verify each point, push back when it is wrong, no performative agreement. | auto | superpowers |
| tdd | Test-first: red, green, refactor, one behaviour at a time, through the public interface. | auto | mattpocock/skills (Matt Pocock) |
| principle-boundary-discipline | Validate where data crosses a system boundary; trust types inside; logic in pure functions. | slash only; read per `CODING-STANDARDS.md` | pstack (Lauren Tan, "poteto") |
| principle-make-operations-idempotent | Every state-changing step converges to the same end state however often it runs. | slash only; read per `CODING-STANDARDS.md` | pstack |
| principle-test-behavior-not-implementation | Tests assert what callers can observe, so they survive refactors. | slash only; read per `CODING-STANDARDS.md` | pstack |
| principle-type-system-discipline | Make illegal states unrepresentable. | slash only; read per `CODING-STANDARDS.md` | pstack |
| typescript-best-practices | Discriminated unions, branded types, no `as`, exhaustiveness, boundary parsing. Loads for `.ts` and `.tsx`. | slash only; read per `CODING-STANDARDS.md` | pstack |

## Installed plugins

Installed once per machine, never copied into repos. They update themselves; the copies above stay pinned.

| Plugin | Install | What for |
|---|---|---|
| mattpocock-skills | `claude plugin install mattpocock-skills@claude-plugins-official` | `setup-matt-pocock-skills` (issue tracker, labels, domain docs per repo), `grill-with-docs` (glossary and ADRs), `grilling`, `domain-modeling`, `diagnosing-bugs`, `code-review`, `writing-for-agents`, `to-spec`, `to-tickets`. |
| superpowers | `claude plugin marketplace add obra/superpowers` then `claude plugin install superpowers@superpowers-dev` | `brainstorming`, `writing-plans`, `executing-plans`, `systematic-debugging`, `test-driven-development`, `using-git-worktrees`, `requesting-code-review`, `subagent-driven-development`. |
| pstack | `claude plugin marketplace add cursor/plugins` then `claude plugin install pstack@cursor-plugins` | The rest of poteto's principles, `poteto-mode`, `blast-radius`, `ketchup`, `bro`, `create-verification-skill`, `interrogate`, `reflect`. |

Before installing any other third-party plugin, skill or MCP server, check who maintains it, what it runs, and what it can reach (`CODING-STANDARDS.md`, Dependencies).
