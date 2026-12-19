# 0001. Shared skills ship as one plugin; repos carry only config

Status: accepted (came with devhome-repo).

## Context

Skills in the home repo's `.claude/skills/` load only in sessions started in the home repo. Sessions and parallel agents started inside a child repo or its worktrees do not see them. Copying skills into each repo creates drift: the same skill at different versions, and nobody owns moving them. `~/.claude/skills` reaches every session but is unversioned and invisible. Matt Pocock's model is: skills identical everywhere, installed once; each repo holds only small Markdown files in `docs/agents/` that skills read at run time.

## Decision

1. Shared skills are packaged as a Claude Code plugin `devhome`, from a marketplace `devhome` in this repo (`plugins/devhome/`; `.claude/skills` links to each skill). The plugin root is a subfolder so it never picks up this repo's own settings or MCP config. It is installed once per machine, from the local clone.
2. Repos do not copy shared skills. A repo keeps its own `.claude/skills/` only for skills written or changed for that repo.
3. Per-repo variation lives in `docs/agents/`: `issue-tracker.md`, `triage-labels.md`, `domain.md`, `verify.md`, `repo.md`. `/setup-repo` writes them; `scripts/repo-check.sh` checks them.
4. A starter set of third-party skills (from superpowers, Matt Pocock's skills, pstack) is bundled inside the `devhome` plugin, so a new setup can work from the first session. They are not pinned: `scripts/update-skills.sh` fetches the latest of exactly those skills, shows the change and its risky lines, and applies it only on the owner's yes. `plugins/devhome/skills.sources.json` lists them and records the last fetch. The full sets are installed as their own plugins; then that set's starter copies are removed.

## Consequences

- A skill change is one commit here; `claude plugin update devhome@devhome` is the release.
- Each machine installs the plugin once. `repo-check` reports a missing or stale install.
- Outside the home repo the skills are namespaced (`/devhome:wrap-up`); inside it the plugin is off and they load through `.claude/skills` without the prefix (`/wrap-up`, `/setup-repo`).
- Upstream skills are never modified or renamed.
- Plugin skills are namespaced, so the full sets never collide (`pstack:tdd`, `mattpocock-skills:tdd`); where two do the same job, the owner's pick is written in `AGENTS.md`.
- A starter copy left next to its installed full plugin loads twice; `repo-check` reports it as `DUPLICATE devhome/<skill>`.

## Alternatives rejected

- Copies per repo: drift by design.
- `~/.claude/skills`: works, but unversioned and invisible; Matt calls it a stopgap.
