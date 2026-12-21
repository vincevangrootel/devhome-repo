#!/bin/sh
# Based on git-guardrails-claude-code from mattpocock/skills (MIT).
# Runs in every repo through the devhome plugin (hooks.json here), and in the home repo through .claude/settings.json.
# Blocks destructive git commands. Plain "git push" is allowed: pushes are approved in chat (GUARDRAILS.md).
# After an explicit yes in chat, given after the block, for one exact command, the agent reruns it with GIT_GUARD_APPROVED=1 in front.
# No permission prompt on purpose: in bypass-permissions mode a prompt would run without asking.
# It checks the whole command text, so a command that only mentions a pattern is blocked too.

INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
APPROVED='GIT_GUARD_APPROVED=1 *'
# Agents other than Claude Code and Codex may put the command elsewhere: then check the whole input, so nothing slips through.
if [ -z "$COMMAND" ]; then COMMAND=$INPUT; APPROVED='*"GIT_GUARD_APPROVED=1 *'; fi

# Join lines continued with a backslash, so a flag on the next line is seen too.
TEXT=$(printf '%s\n' "$COMMAND" | sed -e ':a' -e '/\\$/{' -e 'N' -e 's/\\\n/ /' -e 'ba' -e '}')
# Only unstaging (restore --staged <paths>, no other option) keeps the files as they are, so it is not checked.
TEXT=$(printf '%s\n' "$TEXT" | sed -E 's/restore (--staged|-S)( --)?( +[^-;&| ][^;&| ]*)+ *($|[;&|])/unstage \4/g')

# Patterns match the subcommand, so `git -C <dir> branch -D` and `git -c x=y reset --hard` are caught too.
# ARGS is anything between the subcommand and the flag, up to the next ; & or |,
# so a flag at the end counts and a flag of the next command does not.
ARGS='([^;&|]* )?'
# ALL is everything here or in a parent folder (. ./ .. ../.. * :/), quoted or not. One file such as .mcp.json is not.
ALL='["'"'"'\\]*((\.\.?/)*(\.\.?/?|\*)|:/\*?)([^a-zA-Z0-9_./*-]|$)'
for pattern in \
  "reset ${ARGS}--hard" \
  "clean ${ARGS}(-[a-zA-Z]*f|--force)" \
  "branch ${ARGS}(-[a-zA-Z]*[Df]|--force)" \
  "worktree remove ${ARGS}(-f|--force)" \
  "checkout ${ARGS}(-f|--force|${ALL})" \
  "restore ${ARGS}${ALL}" \
  "switch ${ARGS}(-[a-zA-Z]*f|--force|--discard-changes)" \
  'stash clear' \
  "update-ref ${ARGS}-d" \
  'filter-(branch|repo)' \
  "push ${ARGS}(-[a-zA-Z]*f|--force|--mirror)" \
  "push [^;&|]*[ \"']\+[^ ]"
do
  if printf '%s\n' "$TEXT" | grep -qE "$pattern"; then
    # shellcheck disable=SC2254 # APPROVED is a pattern on purpose
    case "$COMMAND" in $APPROVED) exit 0 ;; esac
    echo "BLOCKED: '$COMMAND' matches '$pattern'. It can lose work or rewrite history. Stop here and end your turn: say in chat what would be lost and ask for this exact command. The request that led to this block is not the yes, even if it named this command. Only after an explicit yes in a new message from the user, rerun it with GIT_GUARD_APPROVED=1 in front. If this command only mentions it as text, nothing is at risk: put the text in a file with the file editor instead." >&2
    exit 2
  fi
done
exit 0
