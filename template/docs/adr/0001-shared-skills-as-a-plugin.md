# 0001. Shared skills ship as one plugin; repos carry only config

Status: accepted (came with devhome-repo).

## Context

Skills in the home repo's `.claude/skills/` load only in sessions started in the home repo. Sessions and parallel agents started inside a child repo or its worktrees do not see them. Copying skills into each repo creates drift: the same skill at different versions, and nobody owns moving them. `~/.claude/skills` reaches every session but is unversioned and invisible. Matt Pocock's model is: skills identical everywhere, installed once; each repo holds only small Markdown files in `docs/agents/` that skills read at run time.

## Decision

1. Shared skills are packaged as a Claude Code plugin `home`, from a marketplace `home` in this repo (`plugins/home/`; `.claude/skills` links to each skill). The plugin root is a subfolder so it never picks up this repo's own settings or MCP config. It is installed once per machine, from the local clone.
2. Repos do not copy shared skills. A repo keeps its own `.claude/skills/` only for skills written or changed for that repo.
3. Per-repo variation lives in `docs/agents/`: `issue-tracker.md`, `triage-labels.md`, `domain.md`, `verify.md`, `repo.md`. `/home:setup-repo` writes them; `scripts/repo-check.sh` checks them.
4. Third-party skill sets (superpowers, Matt Pocock's skills, pstack) are bundled whole inside the `home` plugin, so one install gives every machine the same set. They are not pinned: `scripts/update-skills.sh` fetches the latest, shows the change and its risky lines, and applies it only on the owner's yes. `plugins/home/skills.sources.json` records the last fetch.

## Consequences

- A skill change is one commit here; `claude plugin update home@home` is the release.
- Each machine installs the plugin once. `repo-check` reports a missing or stale install.
- Outside the home repo the skills are namespaced (`/home:setup-repo`).
- Two sets can use the same skill name; the sources file renames one (`pstack-tdd`, `pstack-teach`).
- Installing the upstream plugins as well would load those skills twice; it is not needed.

## Alternatives rejected

- Copies per repo: drift by design.
- `~/.claude/skills`: works, but unversioned and invisible; Matt calls it a stopgap.
