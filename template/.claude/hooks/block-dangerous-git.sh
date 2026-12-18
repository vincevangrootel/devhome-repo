#!/bin/sh
# Based on git-guardrails-claude-code from mattpocock/skills (MIT).
# Blocks destructive git commands. Plain "git push" is allowed: pushes are approved in chat (GUARDRAILS.md).
# After an explicit yes in chat for one exact command, the agent reruns it with GIT_GUARD_APPROVED=1 in front.
# No permission prompt on purpose: in bypass-permissions mode a prompt would run without asking.
# It checks the whole command text, so a command that only mentions a pattern is blocked too.

COMMAND=$(jq -r '.tool_input.command // empty')

# Patterns match the subcommand, so `git -C <dir> branch -D` and `git -c x=y reset --hard` are caught too.
for pattern in \
  'reset --hard' \
  'clean -[a-zA-Z]*f' \
  'branch -D' \
  'branch (-d -f|-f -d|-df|-fd|--delete --force|--force --delete)' \
  'worktree remove (-f|--force)' \
  'checkout \.' \
  'checkout -- \.' \
  'restore \.' \
  'push --force' \
  'push -f( |$)' \
  'push .*\+[^ ]'
do
  if printf '%s\n' "$COMMAND" | grep -qE "$pattern"; then
    case "$COMMAND" in GIT_GUARD_APPROVED=1\ *) exit 0 ;; esac
    echo "BLOCKED: '$COMMAND' matches '$pattern'. Ask in chat for this exact command. Only after an explicit yes, rerun it with GIT_GUARD_APPROVED=1 in front." >&2
    exit 2
  fi
done
exit 0
