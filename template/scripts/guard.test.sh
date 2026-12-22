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
# The next ones need real folders: docs/ is one here.
mkdir "$d/docs"
# shellcheck disable=SC2016 # the commands are text, nothing may expand
for c in 'git checkout docs' 'git checkout docs/' 'git checkout nosuch/' 'git checkout HEAD docs' 'git checkout HEAD~1 docs' 'git checkout -q docs' \
         'git -C . checkout docs' 'git restore docs>/dev/null' 'bash -c "git restore docs"' 'bash -c "git checkout docs"' 'git restore '\''*.html'\''' \
         'git checkout -- "*.html"' 'git checkout HEAD '\''*.html'\''' 'git restore \*.html' 'git restore '\'':(top).'\''' \
         'git restore '\'':(glob)**'\''' 'git reset --har' 'git reset --me' 'git push origin x --forc' 'git push --mirro' 'git switch --discard main' \
         'git checkout --forc main' 'git clean --forc' 'git branch --forc x y' 'git worktree remove --forc x' 'git rm -rf docs' \
         'git rm -r --force docs' 'git -C '\''/a b'\'' rm -rf docs' 'git rm docs -rf' 'GIT_GUARD_APPROVED=1 git status $(git stash clear)' \
         'GIT_GUARD_APPROVED=1 echo `git stash clear`'; do
  incwd "$c"; [ $? -eq 2 ] || fail "guard let through: $c"
done
# shellcheck disable=SC2016
for c in 'git checkout main' 'git checkout -b docs' 'git checkout -b docs origin/main' 'git checkout --track origin/docs' 'git checkout Makefile' \
         'git checkout claude/fix-docs' 'git checkout main 2>/dev/null' 'git checkout main > out' 'git restore Makefile > out' \
         'git restore a.txt 2> docs' 'git restore '\''a b.txt'\''' 'git rm -r --cached docs' 'git rm -rf --cached docs' 'git rm a.txt' 'git rm -r docs' \
         'git status; rm -rf docs' 'rm -rf docs' 'git restore --staged --source=HEAD~1 .' 'git push origin x --follow-tags' 'git branch --format=%h' \
         'pnpm clean --filter x' 'git push --porcelain' 'git push --progress origin x' 'GIT_GUARD_APPROVED=1 git checkout docs' \
         'GIT_GUARD_APPROVED=1 git restore '\'':(top)'\'''; do
  incwd "$c" || fail "guard blocked: $c"
done
rm -r "$d"
# A commit where git has no name would carry the computer's account name (seen in a live test).
d=$(mktemp -d); git init -q "$d"
noname() { jq -n --arg c "$1" --arg d "$d" '{cwd:$d,tool_input:{command:$c}}' | GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 sh "$hook" 2>/dev/null; }
for c in 'git commit -m x' 'git add a && git commit -m x' 'git -c user.name=S commit -m x' 'git merge main' 'git revert HEAD' \
         'git cherry-pick abc' 'git rebase main'; do
  noname "$c"; [ $? -eq 2 ] || fail "guard let through a commit without a name: $c"
done
for c in 'git -c user.name=S -c user.email=s@x commit -m x' 'git merge --ff-only origin/main' 'git merge-base a b' 'git merge --abort' \
         'git status' 'git log -1' 'GIT_GUARD_APPROVED=1 git commit -m x'; do
  noname "$c" || fail "guard blocked: $c"
done
git -C "$d" config user.name S; git -C "$d" config user.email s@x
noname 'git commit -m x' || fail "guard blocked a commit in a repo with a name"
rm -rf "$d"
# The message says that the first request is not the yes: an agent once approved itself.
printf '{"tool_input":{"command":"git stash clear"}}' | sh "$hook" 2>&1 | grep -q 'is not the yes' || fail "the block message does not ask for a new yes"
echo "guard self-test: ok"
