#!/bin/sh
# Based on git-guardrails-claude-code from mattpocock/skills (MIT).
# Runs in every repo through the devhome plugin (hooks.json here), and in the home repo through .claude/settings.json.
# Blocks destructive git commands. Plain "git push" is allowed: pushes are approved in chat (GUARDRAILS.md).
# After an explicit yes in chat, given after the block, for one exact command, the agent reruns it with GIT_GUARD_APPROVED=1 in front.
# No permission prompt on purpose: in bypass-permissions mode a prompt would run without asking.
# It checks the whole command text, so a command that only mentions a pattern is blocked too.

INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
START='^'
# Agents other than Claude Code and Codex may put the command elsewhere: then check the whole input, so nothing slips through.
if [ -z "$COMMAND" ]; then COMMAND=$INPUT; START='"'; fi

# Join lines continued with a backslash, so a flag on the next line is seen too.
RAW=$(printf '%s\n' "$COMMAND" | sed -e ':a' -e '/\\$/{' -e 'N' -e 's/\\\n/ /' -e 'ba' -e '}')
# The approval covers the first command only: what is chained after it (; & |) or runs inside it ($( ) or backticks) is still checked.
RAW=$(printf '%s\n' "$RAW" | sed "1s/${START}GIT_GUARD_APPROVED=1 [^;&|(\`]*//")

# What the patterns see: no quotes, single spaces. Left out, because they lose nothing: unstaging (restore --staged <paths>),
# and the script or image names in "npm run clean -- --force" and "docker push x --force".
TEXT=$(printf '%s\n' "$RAW" | tr -d "\"'\\\\" | tr -s '\t ' '  ' | sed -E \
  -e 's/restore ((-q|--quiet) )?(--staged|-S)( -q| --quiet| --source=[^ ;&|]+| --)*( [^-;&| ][^;&| ]*)+ *($|[;&|])/unstage \6/g' \
  -e 's/(npm|pnpm|yarn|bun) run [a-zA-Z:_-]+/\1/g' -e 's/(docker|podman)( image)? push/\1/g')

blocked() {
  echo "BLOCKED: '$COMMAND' matches '$1'. It can lose work or rewrite history. Stop here and end your turn: say in chat what would be lost and ask for this exact command. The request that led to this block is not the yes, even if it named this command. Only after an explicit yes in a new message from the user, rerun it as the first command, with GIT_GUARD_APPROVED=1 in front. If this command only mentions it as text, nothing is at risk: put the text in a file with the file editor instead." >&2
  exit 2
}

# Patterns match the subcommand, so `git -C <dir> branch -D` and `git -c x=y reset --hard` are caught too.
# ARGS is anything between the subcommand and the flag, up to the next ; & or |,
# so a flag at the end counts and a flag of the next command does not.
ARGS='([^;&|]* )?'
# Git also accepts a shortened flag (--har), so the patterns hold the shortest form that is enough.
# ALL is everything here or in a parent folder (. ./ .. ../.. * :/ :(top) $PWD). One file such as .mcp.json is not.
ALL='((\.\.?/)*(\.\.?/?|\*)|:/\*?|:\([a-z,]+\)[.*/]*|\$\{?PWD\}?/?)([^a-zA-Z0-9_./*-]|$)'
for pattern in \
  "reset ${ARGS}--(ha|me)" \
  "clean ${ARGS}(-[a-zA-Z]*f|--fo)" \
  "branch ${ARGS}(-[a-zA-Z]*[DMf]|--forc)" \
  "worktree remove ${ARGS}(-f|--f)" \
  "checkout ${ARGS}(-[a-zA-Z]*[fB]|--fo|${ALL})" \
  "restore ${ARGS}${ALL}" \
  "switch ${ARGS}(-[a-zA-Z]*[fC]|--fo|--di)" \
  'stash clear' \
  'reflog (expire|delete)' \
  "update-ref ${ARGS}-d" \
  'filter-(branch|repo)' \
  "push ${ARGS}(-[a-zA-Z]*f|--for|--mi|--pru)" \
  'push [^;&|]* \+[^ ]'
do
  if printf '%s\n' "$TEXT" | grep -qE "$pattern"; then blocked "$pattern"; fi
done

# Restoring a whole folder loses every unsaved edit in it: `git restore src`, `git checkout -- src`, `git checkout src`. Named files are fine.
# A path counts as a folder when it is one, ends in /, or has no dot and is not a file here (so an unknown name asks first).
# Without `--`, a name after checkout is usually a branch: there only an existing folder or a name ending in / counts.
# A quoted wildcard ('*.html') reaches into every folder, so it counts too.
# shortcut: a path is looked up in the session's folder, not in the one `cd` or `git -C` names; a folder with a dot in its name slips through there.
CWD=$(printf '%s' "$INPUT" | jq -r '.cwd // empty' 2>/dev/null)
GIT="git( +-[^ ;&|]+( +(\"[^\"]*\"|'[^']*'|[^-\"' ;&|][^ ;&|]*))?)* +"
folders() {
printf '%s\n' "$RAW" | grep -oE "$GIT(restore|checkout) +[^;&|]*" | while IFS= read -r c; do
  branch=''
  case "$c" in
    *checkout*' -- '*) args=${c##* -- } ;;
    *checkout*) args=${c#*checkout }; branch=1; case " $args" in *" -b "*|*" --orphan "*|*" -t "*|*" --track"*) continue ;; esac ;;
    *) args=${c#*restore } ;;
  esac
  case " $args " in *" -W "*|*" --worktree "*|*" -SW "*|*" -WS "*) ;; *" --staged "*|*" -S "*) continue ;; esac
  if printf '%s' "$args" | grep -qE "(^| )[\"'][^\"']*[*?]|\\\\[*?]"; then echo "$args"; continue; fi
  skip=''
  { printf '%s' "$args" | xargs -n1 printf '%s\n' 2>/dev/null || printf '%s\n' "$args" | tr -d "\"'" | tr ' ' '\n'; } | while IFS= read -r p; do
    [ -z "$skip" ] || { skip=''; continue; }
    case "$p" in '#'*) break ;; -s|--source|-U|--conflict|--pathspec-from-file|'>'|'>>'|'<'|[0-9]'>') skip=1; continue ;; -*|''|[\<\>]*|[0-9][\<\>]*) continue ;; esac
    p=${p%%[<>]*}
    p=${p%)}
    case "$p" in /*) f=$p ;; *) f=$CWD/$p ;; esac
    [ ! -f "$f" ] || continue
    last=${p##*/}
    if [ -d "$f" ] || [ -z "$last" ]; then echo "$p"; elif [ -z "$branch" ]; then case "$last" in *.*) ;; *) echo "$p" ;; esac; fi
  done
done
}
FOLDER=$(folders | head -1)
[ -z "$FOLDER" ] || blocked "restore of a whole folder: $FOLDER"

# `git rm -f` deletes files with their unsaved edits. With --cached it leaves the files alone.
if printf '%s\n' "$RAW" | grep -oE "${GIT}rm +[^;&|]*" | grep -v -e '--cached' | grep -qE ' (-[a-zA-Z]*f|--fo)'; then blocked 'rm -f'; fi

# Without user.name or user.email, git signs a commit with the computer's account name, and a push makes that public.
# Only checked when the agent says which folder it is in (cwd). It needs no yes: passing the name fixes it.
# shortcut: the name is looked up in the session's folder, not in the one `cd` or `git -C` names; there, pass it with -c.
if [ -n "$CWD" ]; then
  MISSING=$(printf '%s\n' "$RAW" | grep -oE "${GIT}(commit|merge|revert|cherry-pick|rebase)( [^;&|]*|$|[;&|)\`])" | grep -vE ' --(ff-only|abort|quit)( |$)' | while IFS= read -r c; do
    for k in name email; do
      case "$c" in (*"user.$k="*) continue ;; esac
      [ -n "$(git -C "$CWD" config "user.$k" 2>/dev/null)" ] || echo "user.$k"
    done
  done | head -1)
  if [ -n "$MISSING" ]; then
    echo "BLOCKED: git has no $MISSING here, so '$COMMAND' would sign the work with this computer's account name. Use the Commit as line in the home repo's AGENTS.md: git -c user.name=\"...\" -c user.email=\"...\" commit ... If there is none, ask the user which name and email to use. Nothing was run." >&2
    exit 2
  fi
fi
exit 0
