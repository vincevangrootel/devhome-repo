#!/bin/sh
# Based on git-guardrails-claude-code from mattpocock/skills (MIT).
# Runs in every repo through the devhome plugin (hooks.json here), and in the home repo through .claude/settings.json.
# Blocks destructive git commands. Plain "git push" is allowed: pushes are approved in chat (GUARDRAILS.md).
# After an explicit yes in chat for one exact command, the agent reruns it with GIT_GUARD_APPROVED=1 in front.
# No permission prompt on purpose: in bypass-permissions mode a prompt would run without asking.
# It checks the whole command text, so a command that only mentions a pattern is blocked too.

INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
APPROVED='GIT_GUARD_APPROVED=1 *'
# Agents other than Claude Code and Codex may put the command elsewhere: then check the whole input, so nothing slips through.
if [ -z "$COMMAND" ]; then COMMAND=$INPUT; APPROVED='*"GIT_GUARD_APPROVED=1 *'; fi

# Join lines continued with a backslash, so a flag on the next line is seen too.
TEXT=$(printf '%s\n' "$COMMAND" | sed -e ':a' -e '/\\$/{' -e 'N' -e 's/\\\n/ /' -e 'ba' -e '}')

# Patterns match the subcommand, so `git -C <dir> branch -D` and `git -c x=y reset --hard` are caught too.
# ARGS is anything between the subcommand and the flag, up to the next ; & or |,
# so a flag at the end counts and a flag of the next command does not.
ARGS='([^;&|]* )?'
# ALL is the whole folder or a parent (. ./ .. ../..), not one file such as .mcp.json or ../a.txt.
ALL='(\.\./)*\.\.?/?([^a-zA-Z0-9_./-]|$)'
for pattern in \
  "reset ${ARGS}--hard" \
  "clean ${ARGS}(-[a-zA-Z]*f|--force)" \
  "branch ${ARGS}(-[a-zA-Z]*[Df]|--force)" \
  "worktree remove ${ARGS}(-f|--force)" \
  "checkout ${ARGS}(-f|--force|${ALL})" \
  "restore ${ALL}" \
  'filter-(branch|repo)' \
  "push ${ARGS}(-[a-zA-Z]*f|--force)" \
  "push [^;&|]*[ \"']\+[^ ]"
do
  if printf '%s\n' "$TEXT" | grep -qE "$pattern"; then
    # shellcheck disable=SC2254 # APPROVED is a pattern on purpose
    case "$COMMAND" in $APPROVED) exit 0 ;; esac
    echo "BLOCKED: '$COMMAND' matches '$pattern'. Ask in chat for this exact command. Only after an explicit yes, rerun it with GIT_GUARD_APPROVED=1 in front." >&2
    exit 2
  fi
done
exit 0
