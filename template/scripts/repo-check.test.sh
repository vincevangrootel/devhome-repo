#!/bin/sh
# Self-test for repo-check.sh on throwaway fixtures. Run: sh scripts/repo-check.test.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
g() { d=$1; shift; git -C "$d" -c user.name=t -c user.email=t@example.invalid "$@"; }

# Home repo with one plugin skill, linked.
mkdir -p "$t/home/plugins/home/.claude-plugin" "$t/home/plugins/home/skills/s1" "$t/home/.claude/skills" "$t/repos"
printf '{ "version": "1.0.0" }\n' > "$t/home/plugins/home/.claude-plugin/plugin.json"
printf -- '---\nname: s1\n---\n' > "$t/home/plugins/home/skills/s1/SKILL.md"
ln -s ../../plugins/home/skills/s1 "$t/home/.claude/skills/s1"
printf '{"plugins":{"home@home":[{"version":"1.0.0"}]}}\n' > "$t/plugins.json"
printf -- '- bare: "%s/bare"\n- good: "%s/good"\n- example: "%s/<name>"\n' "$t/repos" "$t/repos" "$t/repos" > "$t/home/AGENTS.md"

# bare: a clone with nothing set up. good: fully set up.
git init -q "$t/repos/bare"; git init -q "$t/repos/good"
mkdir -p "$t/repos/good/docs/agents" "$t/home/wiki/good"
for f in issue-tracker domain verify repo; do : > "$t/repos/good/docs/agents/$f.md"; done
printf 'see docs/agents/\nDecisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"
printf '.worktrees/\n' >> "$t/repos/good/.git/info/exclude"
: > "$t/home/wiki/good/index.md"; : > "$t/home/wiki/good/decisions.md"

run() { HOME_REPO="$t/home" REPOS="$t/repos" PLUGINS_JSON="$t/plugins.json" sh "$here/repo-check.sh" || true; }
check() { printf '%s\n' "$out" | grep -q "$1" || { echo "FAIL: expected '$1' in:"; echo "$out"; exit 1; }; }
none()  { ! printf '%s\n' "$out" | grep -q "$1" || { echo "FAIL: did not expect '$1' in:"; echo "$out"; exit 1; }; }

out=$(run)
check 'NO-AGENTS bare'; check 'NO-CONFIG bare: docs/agents/repo.md'; check 'NO-EXCLUDE bare'
check 'NO-WIKI bare: no wiki/bare/index.md'; check 'NO-WIKI bare: no wiki/bare/decisions.md'
none ' good'; none '<name>'; none 'NO-LINK'; none 'INSTALL'; check '== 8 findings'

# A missing clone, a missing pointer, a wiki pointer.
printf -- '- gone: "%s/gone"\n' "$t/repos" >> "$t/home/AGENTS.md"; out=$(run); check 'NO-CLONE gone'
printf 'see docs/agents/\n' > "$t/repos/good/AGENTS.md"; out=$(run); check 'NO-WIKI-POINTER good'
printf 'Decisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"; out=$(run); check 'NO-POINTER good'
printf 'see docs/agents/\nDecisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"

# A copied plugin skill is a duplicate, unless the repo says it is its own copy.
mkdir -p "$t/repos/good/.claude/skills/s1"; : > "$t/repos/good/.claude/skills/s1/SKILL.md"
out=$(run); check 'DUPLICATE good/s1'
printf 'Own copy: s1, changed for this repo\n' >> "$t/repos/good/AGENTS.md"; out=$(run); none 'DUPLICATE good/s1'

# CI: code without a pull_request workflow, unless excepted.
g "$t/repos/good" commit -q --allow-empty -m init
: > "$t/repos/good/run.sh"; git -C "$t/repos/good" add run.sh
out=$(run); check 'NO-CI good'
mkdir -p "$t/repos/good/.github/workflows"; printf 'on:\n  pull_request:\n' > "$t/repos/good/.github/workflows/ci.yml"
out=$(run); none 'NO-CI good'

# Production needs staging.
printf '| Production | https://x.example |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); check 'NO-STAGING good'
printf '| Production | https://x.example |\n| Staging | none |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); check 'NO-STAGING good'
printf '| Production | https://x.example |\n| Staging | not needed: tested locally |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); none 'NO-STAGING good'
printf '| Production | none |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); none 'NO-STAGING good'

# Plugin link and install state.
rm "$t/home/.claude/skills/s1"; out=$(run); check 'NO-LINK home/s1'
printf '{"plugins":{"home@home":[{"version":"0.9.0"}]}}\n' > "$t/plugins.json"; out=$(run); check 'OLD-INSTALL home@home 0.9.0'
printf '{"plugins":{}}\n' > "$t/plugins.json"; out=$(run); check 'NOT-INSTALLED home@home'

echo "repo-check self-test: ok"
