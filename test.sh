#!/bin/sh
# End-to-end check of the kit: SETUP.md step 4 on a throwaway folder, the git guard, repo-check.
# Run: sh test.sh. Needs git and jq.
set -e
kit=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail() { echo "FAIL: $*"; exit 1; }

# repo-check's own self-test.
sh "$kit/template/scripts/repo-check.test.sh"

# SETUP step 4.1 and 4.2: copy the template and fill the four placeholders.
h="$t/home"; mkdir -p "$t/repos"
cp -R "$kit/template" "$h"
grep -rl '{{' "$h" | while IFS= read -r f; do
  sed -e "s|{{OWNER}}|Sam|g" -e "s|{{HOME_NAME}}|home|g" -e "s|{{HOME}}|$h|g" -e "s|{{REPOS}}|$t/repos|g" "$f" > "$f.tmp"
  mv "$f.tmp" "$f"
done
left=$(grep -rn '{{OWNER}}\|{{HOME}}\|{{HOME_NAME}}\|{{REPOS}}' "$h" || true)
[ -z "$left" ] || fail "placeholders left after setup: $left"
# Only setup-repo's own run-time fields may still hold {{...}}.
other=$(grep -rln '{{' "$h" | grep -v -e '/skills/setup-repo/' -e '/.github/' || true)
[ -z "$other" ] || fail "unexpected {{ in: $other"
for f in .claude/settings.json .claude-plugin/marketplace.json plugins/home/.claude-plugin/plugin.json; do
  jq empty "$h/$f" || fail "invalid JSON: $f"
done

# SETUP step 4.5 to 4.7: link skills, executable bits, commit.
link() { (cd "$h/.claude/skills" && for d in ../../plugins/home/skills/*/; do s=$(basename "$d"); [ -e "$s" ] || ln -s "../../plugins/home/skills/$s" "$s"; done); }
link; link  # twice: must be safe to rerun
[ -z "$(find "$h/plugins" -type l)" ] || fail "stray link inside plugins/"
chmod +x "$h/.claude/hooks/block-dangerous-git.sh" "$h"/scripts/*.sh
git init -q -b main "$h"; git -C "$h" add -A
git -C "$h" -c user.name=t -c user.email=t@example.invalid commit -q -m 'Set up home repo'

# The git guard, from inside the new home repo (SETUP step 5.2).
sh "$h/scripts/guard.test.sh"

# Every skill is complete: SKILL.md whose name matches its folder; copies name their source and license.
for d in "$h"/plugins/home/skills/*/; do
  s=$(basename "$d")
  grep -q "^name: $s\$" "$d/SKILL.md" || fail "skill $s: SKILL.md missing or name does not match"
done
for s in verification-before-completion receiving-code-review tdd typescript-best-practices principle-boundary-discipline \
         principle-make-operations-idempotent principle-test-behavior-not-implementation principle-type-system-discipline; do
  grep -q '^source: https://github.com/.*MIT' "$h/plugins/home/skills/$s/SKILL.md" || fail "skill $s: no source and license line"
done
node --check "$h/plugins/home/skills/verify-site/scripts/verify.mjs" || fail "verify-site script does not parse"

# Every file the rules point to exists.
# shellcheck disable=SC2016 # literal backticks in the pattern, nothing to expand
for f in $(grep -oh '`[A-Za-z/.-]*\.md`' "$h/AGENTS.md" "$h/docs/how-it-works.md" "$h/CODING-STANDARDS.md" | tr -d '`' | sort -u); do
  case "$f" in docs/agents/*|wiki/*/*|index.md|decisions.md) continue ;; esac  # written per repo later
  [ -e "$h/$f" ] || [ -e "$h/wiki/$f" ] || fail "referenced file missing: $f"
done

# repo-check in the fresh home repo: one pointed repo, not set up yet, must be reported.
git init -q "$t/repos/app"
printf -- '- app (an app): "%s/app". Clone from git@example.com:app.git if missing.\n' "$t/repos" >> "$h/AGENTS.md"
out=$(PLUGINS_JSON=/nonexistent sh "$h/scripts/repo-check.sh" || true)
printf '%s\n' "$out" | grep -q 'NO-AGENTS app' || fail "repo-check missed the new repo: $out"
printf '%s\n' "$out" | grep -q 'NO-LINK' && fail "skills not linked: $out"
printf '%s\n' "$out" | grep -q 'NO-CI home' && fail "home repo has no CI: $out"

echo "kit test: ok"
