# Skills

What every shared skill does. When you add, remove or change a skill in `plugins/home/skills/`, update its row here in the same commit, bump the version in `plugins/home/.claude-plugin/plugin.json`, and add its link in `.claude/skills/`. Then run `claude plugin marketplace update home && claude plugin update home@home` on each machine.

Outside the home repo the skills are named `home:<skill>`. Inside it they load unprefixed through `.claude/skills`, and the plugin is switched off there so nothing loads twice.

**How it starts**: *auto* means the agent can load it when the task fits. *Slash only* means it runs only when you type the command (`disable-model-invocation: true`).

## Shared skills (`plugins/home/skills/`)

| Skill | What it does | How it starts | Source |
|---|---|---|---|
| setup-repo | Onboards or repairs a repo: clone, `docs/agents/`, pointer block, wiki folder, `.worktrees` exclude, dry run of its checks. Branches only, never pushes. | slash only: `/home:setup-repo <name or URL>` | home-repo-starter |
| wrap-up | Ends a session: decisions, wiki, git cleanup, draft issues, unproven claims, skills, memory. Shows one plan, acts on approved groups only. | slash only: `/home:wrap-up` | home-repo-starter |

## Installed plugins

Installed per machine, never copied into repos.

| Plugin | Install | What for |
|---|---|---|
| mattpocock-skills | `claude plugin install mattpocock-skills@claude-plugins-official` | `setup-matt-pocock-skills` (issue tracker, labels, domain docs per repo), `grill-with-docs` (glossary and ADRs), `tdd`, `diagnosing-bugs`, `code-review`, `writing-for-agents`, and more. |
