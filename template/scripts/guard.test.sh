#!/bin/sh
# Self-test for the git guard hook. Run: sh scripts/guard.test.sh. Needs jq.
# The dangerous commands live in this file, not on the command line, so the hook does not block the test itself.
hook="$(cd "$(dirname "$0")/.." && pwd)/.claude/hooks/block-dangerous-git.sh"
fail() { echo "FAIL: $*"; exit 1; }
guard() { printf '{"tool_input":{"command":"%s"}}' "$1" | sh "$hook" 2>/dev/null; }

for c in 'git push --force' 'git push -f origin main' 'git push origin +main' 'git -C x reset --hard' \
         'git clean -fd' 'git branch -D x' 'git branch -d -f x' 'git worktree remove --force x' \
         'git checkout .' 'git checkout -- .' 'git restore .' \
         'git filter-branch -f --env-filter x' 'git -C x filter-repo --force'; do
  guard "$c"; [ $? -eq 2 ] || fail "guard let through: $c"
done
for c in 'git push' 'git push -u origin claude/x' 'git status' 'git branch -d x' 'git worktree remove x' \
         'git checkout main' 'ls'; do
  guard "$c" || fail "guard blocked: $c"
done
guard 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked an approved command"
# Another agent's input shape (command not under tool_input): the whole input is checked.
other() { printf '{"toolName":"bash","toolArgs":{"command":"%s"}}' "$1" | sh "$hook" 2>/dev/null; }
other 'git branch -D x'; [ $? -eq 2 ] || fail "guard let through another agent's input"
other 'git status' || fail "guard blocked another agent's safe input"
other 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked another agent's approved command"
echo "guard self-test: ok"
