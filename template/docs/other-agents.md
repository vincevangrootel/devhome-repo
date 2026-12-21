# Other coding agents

This setup is built for Claude Code, and most of it works in any agent. This page says what carries over, and how to give Codex, Gemini CLI and GitHub Copilot the shared skills and the git guard too.

## What works where

| Piece | Claude Code | Other agents |
|---|---|---|
| `AGENTS.md`, guardrails, standards, `docs/`, `docs/agents/`, the wiki | yes | yes, plain Markdown. Codex and Copilot read `AGENTS.md`; Gemini CLI reads it once `~/.gemini/settings.json` has `"context": { "fileName": ["AGENTS.md", "GEMINI.md"] }`. |
| Shared skills | the devhome plugin | link them into `~/.agents/skills/` (below) |
| Git guard | the devhome plugin (`.claude/settings.json` in the home repo) | add the same script as a hook (below) |
| `/setup-repo`, `/wrap-up` | slash commands | ask for the skill by name ("use the wrap-up skill") |

## Shared skills

Codex, Gemini CLI and Copilot all read skills from `~/.agents/skills/`, in every repo. Link each devhome skill there once per machine:

```sh
mkdir -p ~/.agents/skills
for d in "{{HOME}}"/plugins/devhome/skills/*/; do
  s=$(basename "$d"); [ -e ~/.agents/skills/"$s" ] || ln -s "$d" ~/.agents/skills/"$s"
done
```

A skill that already has that name is left alone. Links follow the home repo, so a skill change reaches every agent at once. Codex documents that it follows linked skill folders; if another agent does not show the skills, copy the folders instead (`cp -R`) and copy them again after each change.

When starter copies are removed (a full plugin was installed), their links break. List them with `find ~/.agents/skills -type l ! -exec test -e {} \; -print` and delete them with the owner's yes.

The full plugins (superpowers, Matt's skills, pstack) also publish their skills for other agents; see each project's README.

## Git guard

The guard is `{{HOME}}/plugins/devhome/hooks/block-dangerous-git.sh`. It reads the hook's input on stdin and blocks with exit code 2, which Codex, Gemini CLI and Copilot all treat as "deny". When it cannot find the command where Claude Code and Codex put it, it checks the whole input, so a different input format cannot slip past it.

Add it as a user-level hook so it covers every repo:

- **Codex**: in `~/.codex/hooks.json`:
  ```json
  { "hooks": { "PreToolUse": [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "sh \"{{HOME}}/plugins/devhome/hooks/block-dangerous-git.sh\"" } ] } ] } }
  ```
  Then trust it once with `/hooks`.
- **Gemini CLI**: in `~/.gemini/settings.json`, under `hooks`:
  ```json
  { "hooks": { "BeforeTool": [ { "matcher": "run_shell_command", "hooks": [ { "type": "command", "command": "sh \"{{HOME}}/plugins/devhome/hooks/block-dangerous-git.sh\"" } ] } ] } }
  ```
- **GitHub Copilot CLI**: a file in `~/.copilot/hooks/`, for example `git-guard.json`:
  ```json
  { "version": 1, "hooks": { "preToolUse": [ { "type": "command", "bash": "sh \"{{HOME}}/plugins/devhome/hooks/block-dangerous-git.sh\"", "timeoutSec": 30 } ] } }
  ```
- **Other agents** (Cursor and others): if the agent supports a hook that runs before shell commands and treats exit code 2 as a block, point it at the same script.

Hook formats change; check the agent's own hooks page when something does not fire.

**Prove it works** in each agent after adding it: ask the agent to run `git branch -D guard-test-does-not-exist`. With the guard working, the agent reports `BLOCKED`. Without it, git answers that the branch does not exist. Either way nothing changes, so the test is safe. Until the test shows `BLOCKED`, tell the owner that agent has no git guard.
