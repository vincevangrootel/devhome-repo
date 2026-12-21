#!/bin/sh
# Self-test for repo-check.sh on throwaway fixtures. Run: sh scripts/repo-check.test.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
g() { d=$1; shift; git -C "$d" -c user.name=t -c user.email=t@example.invalid "$@"; }

# Home repo with one plugin skill, linked.
mkdir -p "$t/home/plugins/devhome/.claude-plugin" "$t/home/plugins/devhome/skills/s1" "$t/home/.claude/skills" "$t/repos"
printf '{ "version": "1.0.0" }\n' > "$t/home/plugins/devhome/.claude-plugin/plugin.json"
printf -- '---\nname: s1\n---\n' > "$t/home/plugins/devhome/skills/s1/SKILL.md"
ln -s ../../plugins/devhome/skills/s1 "$t/home/.claude/skills/s1"
printf '{"plugins":{"devhome@devhome":[{"version":"1.0.0"}]}}\n' > "$t/plugins.json"
printf -- '- bare: "%s/bare"\n- good: "%s/good"\n- example: "%s/<name>"\n' "$t/repos" "$t/repos" "$t/repos" > "$t/home/AGENTS.md"

# bare: a clone with nothing set up. good: fully set up.
git init -q "$t/repos/bare"; git init -q "$t/repos/good"
mkdir -p "$t/repos/good/docs/agents" "$t/home/wiki/good"
for f in issue-tracker triage-labels domain verify; do : > "$t/repos/good/docs/agents/$f.md"; done
printf '| Merge | owner |\n' > "$t/repos/good/docs/agents/repo.md"
# A fake gh: lists $FAKE_LABELS, or fails like gh offline when it is unset.
mkdir "$t/bin"
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
printf '#!/bin/sh\n[ -n "$FAKE_LABELS" ] || exit 1\nprintf "%%s\\n" $FAKE_LABELS\n' > "$t/bin/gh"
chmod +x "$t/bin/gh"
printf 'see docs/agents/\nDecisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"
printf '.worktrees/\n' >> "$t/repos/good/.git/info/exclude"
: > "$t/home/wiki/good/index.md"; : > "$t/home/wiki/good/decisions.md"

run() { PATH="$t/bin:$PATH" HOME_REPO="$t/home" REPOS="$t/repos" PLUGINS_JSON="$t/plugins.json" sh "$here/repo-check.sh" || true; }
check() { printf '%s\n' "$out" | grep -q "$1" || { echo "FAIL: expected '$1' in:"; echo "$out"; exit 1; }; }
none()  { ! printf '%s\n' "$out" | grep -q "$1" || { echo "FAIL: did not expect '$1' in:"; echo "$out"; exit 1; }; }

out=$(run)
check 'NO-AGENTS bare'; check 'NO-CONFIG bare: docs/agents/repo.md'; check 'NO-EXCLUDE bare'
check 'NO-WIKI bare: no wiki/bare/index.md'; check 'NO-WIKI bare: no wiki/bare/decisions.md'
none ' good'; none '<name>'; none 'NO-LINK'; none 'INSTALL'; check '== 9 findings'

# A missing clone, a missing pointer, a wiki pointer.
printf -- '- gone: "%s/gone"\n' "$t/repos" >> "$t/home/AGENTS.md"; out=$(run); check 'NO-CLONE gone'
printf 'see docs/agents/\n' > "$t/repos/good/AGENTS.md"; out=$(run); check 'NO-WIKI-POINTER good'
printf 'Decisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"; out=$(run); check 'NO-POINTER good'
printf 'see docs/agents/\nDecisions: home wiki/good/\n' > "$t/repos/good/AGENTS.md"

# A leftover "merge the setup branch" item on a wiki page.
none 'WIKI-MERGE'
# shellcheck disable=SC2016 # literal backticks, nothing to expand
printf -- '- Merge `claude/setup-repo` (Sam)\n' > "$t/home/wiki/good/index.md"; out=$(run); check 'WIKI-MERGE good'
printf -- '- Merge good pull request #2 (Sam)\n' > "$t/home/wiki/good/index.md"; out=$(run); check 'WIKI-MERGE good'
printf -- '- slugify (good PR #3) and the claude/truncate branch wait for the review of Sam.\n' > "$t/home/wiki/good/index.md"; out=$(run); check 'WIKI-MERGE good'
printf -- '- Next: review the open pull requests.\n' > "$t/home/wiki/good/index.md"; out=$(run); check 'WIKI-MERGE good'
printf -- '- Merged pull request #2 on Monday. Sam merges every pull request. Added hours in pull request #4.\n' > "$t/home/wiki/good/index.md"; out=$(run); none 'WIKI-MERGE'
: > "$t/home/wiki/good/index.md"

# A copied plugin skill is a duplicate, unless the repo says it is its own copy.
mkdir -p "$t/repos/good/.claude/skills/s1"; : > "$t/repos/good/.claude/skills/s1/SKILL.md"
out=$(run); check 'DUPLICATE good/s1'
printf 'Own copy: s1, changed for this repo\n' >> "$t/repos/good/AGENTS.md"; out=$(run); none 'DUPLICATE good/s1'

# A starter skill whose full set is installed as a plugin is a duplicate; only for the installed set.
printf '{"sets":[{"plugin":"fullset","skills":["s1"]},{"plugin":"other","skills":["s1"]}]}\n' > "$t/home/plugins/devhome/skills.sources.json"
out=$(run); none 'DUPLICATE devhome/s1'
printf '{"plugins":{"devhome@devhome":[{"version":"1.0.0"}],"fullset@market":[{"version":"2"}]}}\n' > "$t/plugins.json"
out=$(run); check 'DUPLICATE devhome/s1: the fullset plugin is installed'; none 'the other plugin'
printf '{"plugins":{"devhome@devhome":[{"version":"1.0.0"}]}}\n' > "$t/plugins.json"; rm "$t/home/plugins/devhome/skills.sources.json"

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

# Who merges must be written down.
printf '| Production | none |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); check 'NO-MERGE good'
printf '| Merge | owner |\n' > "$t/repos/good/docs/agents/repo.md"; out=$(run); none 'NO-MERGE good'

# Labels: skipped offline; with gh, the repo's own label names from triage-labels.md, else the five defaults.
out=$(run); none 'NO-LABEL'
out=$(FAKE_LABELS="needs-triage needs-info ready-for-agent ready-for-human" run); check 'NO-LABEL good: GitHub label wontfix missing'
out=$(FAKE_LABELS="needs-triage needs-info ready-for-agent ready-for-human wontfix" run); none 'NO-LABEL good'
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
printf '| `wontfix` | `not-doing` | Will not be actioned |\n' > "$t/repos/good/docs/agents/triage-labels.md"
out=$(FAKE_LABELS="wontfix" run); check 'NO-LABEL good: GitHub label not-doing missing'
: > "$t/repos/good/docs/agents/triage-labels.md"

# Plugin link and install state.
rm "$t/home/.claude/skills/s1"; out=$(run); check 'NO-LINK devhome/s1'
printf '{"plugins":{"devhome@devhome":[{"version":"0.9.0"}]}}\n' > "$t/plugins.json"; out=$(run); check 'OLD-INSTALL devhome@devhome 0.9.0'
# Every install counts, not only the first.
printf '{"plugins":{"devhome@devhome":[{"version":"1.0.0"},{"version":"0.9.0","projectPath":"/x/lag"}]}}\n' > "$t/plugins.json"
out=$(run); check 'OLD-INSTALL devhome@devhome 0.9.0 in /x/lag'; none 'OLD-INSTALL devhome@devhome 1.0.0'
printf '{"plugins":{}}\n' > "$t/plugins.json"; out=$(run); check 'NOT-INSTALLED devhome@devhome'

echo "repo-check self-test: ok"
