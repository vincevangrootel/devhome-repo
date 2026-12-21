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
         'git status && git push origin main --force' 'git push origin main \\\n  --force' \
         'git restore -- .' \
         'git restore -- ..' \
         'git restore --worktree .' \
         'git restore -SW .' \
         'git restore -s HEAD .' \
         'git restore :/' \
         'git restore *' \
         'git restore ./*' \
         "git restore '.'" \
         'git restore --staged . --worktree' \
         'git restore --staged x && git restore .' \
         'git checkout -- :/' \
         'git checkout -- *' \
         "git checkout -- '.'" \
         'git switch -f main' \
         'git switch main --force' \
         'git switch --discard-changes main' \
         'git push --mirror' \
         'git push origin --mirror' \
         'git stash clear' \
         'git update-ref -d refs/heads/x' \
         'git checkout -qf main' \
         'git stash  clear' \
         "git push origin x '--force'" \
         "git reset '--hard'" \
         "git restore ':(top)'" \
         "git restore \$PWD" \
         'git reset --merge' \
         'git switch -C x' \
         'git checkout -B x' \
         'git branch -M x' \
         'git push --prune origin' \
         'git reflog expire --all' \
         'git reflog delete HEAD@{1}' \
         'GIT_GUARD_APPROVED=1 git status && git restore .' \
         'GIT_GUARD_APPROVED=1 git stash clear; git branch -D x' \
         'git status; GIT_GUARD_APPROVED=1 git stash clear' \
         'git restore src' \
         'git restore src/' \
         'git restore -q src' \
         'git restore -s HEAD~1 src' \
         'git restore a.txt src' \
         "git -C '/a b/c' restore src" \
         'git checkout -- src' \
         'git checkout HEAD -- src/' \
         'git restore --staged --worktree src' \
         'git restore /tmp' \
         'git restore \".\"'; do
  guard "$c"; [ $? -eq 2 ] || fail "guard let through: $c"
done
for c in 'git push' 'git push -u origin claude/x' 'git status' 'git branch -d x' 'git worktree remove x' \
         'git checkout main' 'ls' \
         'git push origin x --follow-tags' 'git push origin x && rm -f y' 'git push origin x; gh label create a --force' \
         'git push origin x 2>&1 | grep -f z' 'git push -q origin --delete x' 'git branch --format=%h' 'git branch -d feature-f' \
         'git worktree remove x && rm -f y' 'git checkout -b fix-f' 'git clean -n' \
         'git checkout -- .mcp.json' 'git restore .claude/settings.json' 'git restore ../a.txt' \
         'git push origin x; gh pr view 1 -q .a+.b' 'git push origin c++-fix' \
         'git restore --staged .' \
         'git restore -S -- .' \
         'git restore --staged . && git status' \
         'git restore *.md' \
         'git restore src/a.py' \
         'git restore -s HEAD a.txt' \
         'git restore :/src/a.ts' \
         'git checkout -- *.md' \
         'git switch main' \
         'git switch -c fix-f' \
         'git stash' \
         'git stash drop' \
         'git stash list' \
         'git update-ref refs/heads/x y' \
         'git restore --staged -q .' \
         'git restore --staged src' \
         'npm run clean -- --force' \
         'docker push x --force' \
         'git restore a.txt src/b.py' \
         "git restore '/a b/c.txt'" \
         'git restore a.txt 2>/dev/null' \
         'git restore a.txt 2>&1' \
         'git restore -s HEAD~1 a.txt' \
         'git checkout -- src/a.ts' \
         'git checkout src' \
         "git commit -m 'restore the old text'" \
         "git -C x commit -m 'restore the old text'" \
         'GIT_GUARD_APPROVED=1 git stash clear && git status' \
         'git push origin x; date +%F'; do
  guard "$c" || fail "guard blocked: $c"
done
guard 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked an approved command"
# Another agent's input shape (command not under tool_input): the whole input is checked.
other() { printf '{"toolName":"bash","toolArgs":{"command":"%s"}}' "$1" | sh "$hook" 2>/dev/null; }
other 'git branch -D x'; [ $? -eq 2 ] || fail "guard let through another agent's input"
other 'git restore .'; [ $? -eq 2 ] || fail "guard let through another agent's restore"
other 'git status' || fail "guard blocked another agent's safe input"
other 'GIT_GUARD_APPROVED=1 git branch -D x' || fail "guard blocked another agent's approved command"
other 'git restore --staged .' || fail "guard blocked another agent's unstage"
# A file without a dot is known to be a file; a folder with one is known to be a folder.
d=$(mktemp -d); touch "$d/Makefile"; mkdir "$d/v1.2"
incwd() { jq -n --arg c "$1" --arg d "$d" '{cwd:$d,tool_input:{command:$c}}' | sh "$hook" 2>/dev/null; }
incwd 'git restore Makefile' || fail "guard blocked one file: git restore Makefile"
incwd 'git restore v1.2'; [ $? -eq 2 ] || fail "guard let through: git restore v1.2"
rm -r "$d"
# The message says that the first request is not the yes: an agent once approved itself.
printf '{"tool_input":{"command":"git stash clear"}}' | sh "$hook" 2>&1 | grep -q 'is not the yes' || fail "the block message does not ask for a new yes"
echo "guard self-test: ok"
