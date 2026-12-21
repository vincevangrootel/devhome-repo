#!/bin/sh
# Self-test for the git guard hook. Run: sh scripts/guard.test.sh. Needs jq.
# The dangerous commands live in this file, not on the command line, so the hook does not block the test itself.
hook="${GUARD_HOOK:-$(cd "$(dirname "$0")/.." && pwd)/plugins/devhome/hooks/block-dangerous-git.sh}"
fail() { echo "FAIL: $*"; exit 1; }
guard() { printf '{"tool_input":{"command":"%s"}}' "$1" | sh "$hook" 2>/dev/null; }

for c in 'git push --force' 'git push -f origin main' 'git push origin +main' 'git -C x reset --hard' \
         'git clean -fd' 'git branch -D x' 'git branch -d -f x' 'git worktree remove --force x' \
         'git checkout .' 'git checkout -- .' 'git restore .' 'git restore ./' \
         'git restore ..' 'git restore ../..' 'git checkout -- ../' 'git checkout HEAD -- ..' \
         "git push origin '+main'" 'git push origin \"+main\"' \
         'git filter-branch -f --env-filter x' 'git -C x filter-repo --force' \
         'git push origin main --force' 'git push origin main -f' 'git push -uf origin x' 'git push origin main --force-with-lease' \
         'git reset HEAD~1 --hard' 'git clean -d -f' 'git clean -d --force' 'git branch x -D' 'git branch -d x --force' \
         'git worktree remove x --force' 'git worktree remove x -f' 'git checkout HEAD -- .' 'git checkout main -f' \
         'git status && git push origin main --force' 'git push origin main \\\n  --force'; do
  guard "$c"; [ $? -eq 2 ] || fail "guard let through: $c"
done
for c in 'git push' 'git push -u origin claude/x' 'git status' 'git branch -d x' 'git worktree remove x' \
         'git checkout main' 'ls' \
         'git push origin x --follow-tags' 'git push origin x && rm -f y' 'git push origin x; gh label create a --force' \
         'git push origin x 2>&1 | grep -f z' 'git push -q origin --delete x' 'git branch --format=%h' 'git branch -d feature-f' \
         'git worktree remove x && rm -f y' 'git checkout -b fix-f' 'git clean -n' \
         'git checkout -- .mcp.json' 'git restore .claude/settings.json' 'git restore ../a.txt' \
         'git push origin x; gh pr view 1 -q .a+.b' 'git push origin c++-fix'; do
  guard "$c" || fail "guard blocked: $c"
done
guard 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked an approved command"
# Another agent's input shape (command not under tool_input): the whole input is checked.
other() { printf '{"toolName":"bash","toolArgs":{"command":"%s"}}' "$1" | sh "$hook" 2>/dev/null; }
other 'git branch -D x'; [ $? -eq 2 ] || fail "guard let through another agent's input"
other 'git restore .'; [ $? -eq 2 ] || fail "guard let through another agent's restore"
other 'git status' || fail "guard blocked another agent's safe input"
other 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked another agent's approved command"
echo "guard self-test: ok"
