# Glossary

Words that mean something specific in {{OWNER}}'s setup. Agents use these terms as defined here and avoid the synonyms listed. Matt Pocock's `grill-with-docs` and `domain-modeling` skills add to this file when a term gets settled.

| Term | Meaning | Avoid |
|---|---|---|
| Home repo | This repo: where every agent session starts. Holds shared rules, shared skills and one pointer per repo. | hub, meta repo |
| Pointer | One line in `AGENTS.md` under `## Other repos`: name, what it is, local path, where to clone it from. | link, reference |
| Repos root | `{{REPOS}}`: one clone per repo, flat. | workspace |
| Shared skill | A skill in `plugins/devhome/skills/`, loaded in every repo through the `devhome` plugin. | global skill |
| Repo config | The files in a repo's `docs/agents/` that shared skills read at run time. | settings |
| Worktree | A git worktree at `<repo>/.worktrees/<branch>`, one per parallel task. | copy, checkout |
