#!/bin/sh
# End-to-end check of the kit: SETUP.md step 3 on a throwaway folder, the git guard, repo-check.
# Run: sh test.sh. Needs git and jq.
set -e
kit=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail() { echo "FAIL: $*"; exit 1; }

# The scripts' own self-tests.
sh "$kit/template/scripts/repo-check.test.sh"
sh "$kit/template/scripts/update-skills.test.sh"

# SETUP step 3.1 and 3.2: copy the template and fill the four placeholders.
h="$t/home"; mkdir -p "$t/repos"
cp -R "$kit/template" "$h"
grep -rl '{{' "$h" | while IFS= read -r f; do
  sed -e "s|{{OWNER}}|Sam|g" -e "s|{{HOME_NAME}}|home|g" -e "s|{{HOME}}|$h|g" -e "s|{{REPOS}}|$t/repos|g" "$f" > "$f.tmp"
  mv "$f.tmp" "$f"
done
left=$(grep -rn '{{OWNER}}\|{{HOME}}\|{{HOME_NAME}}\|{{REPOS}}' "$h" || true)
[ -z "$left" ] || fail "placeholders left after setup: $left"
# Only setup-repo's own run-time fields may still hold {{...}}; bundled skills are upstream text, left as is.
src="$h/plugins/devhome/skills.sources.json"
own="setup-repo wrap-up verify-site repo-check vet-before-use"
bundled=$(jq -r '.sets[].skills[]' "$src")
other=$(grep -rln '{{' "$h" | grep -v -e '/skills/setup-repo/' -e '/.github/' |
  while IFS= read -r f; do s=$(printf '%s' "$f" | sed -n 's|.*/plugins/devhome/skills/\([^/]*\)/.*|\1|p'); printf '%s\n' "$bundled" | grep -qx "$s" || echo "$f"; done)
[ -z "$other" ] || fail "unexpected {{ in: $other"
for f in .claude/settings.json plugins/devhome/hooks/hooks.json .claude-plugin/marketplace.json plugins/devhome/.claude-plugin/plugin.json plugins/devhome/skills.sources.json; do
  jq empty "$h/$f" || fail "invalid JSON: $f"
done

# Wiki headers are valid YAML: an unquoted title or description must not contain ": ".
bad=$(grep -rnE '^(title|description): [^"].*: ' "$h/wiki" || true)
[ -z "$bad" ] || fail "unquoted colon in a wiki header: $bad"

# SETUP step 3.6 and 3.8: link skills, executable bits, commit.
# The commands come from SETUP.md itself, and also run in zsh, the default shell on a Mac.
sed -n '/^   chmod +x plugins/,/```/p' "$kit/SETUP.md" | sed -e '/```/d' -e 's/^   //' > "$t/link.sh"
[ -s "$t/link.sh" ] || fail "SETUP 3.6 commands not found"
for s in sh zsh; do
  command -v "$s" > /dev/null || continue
  find "$h/.claude/skills" -type l -exec rm {} +
  (cd "$h" && "$s" -e "$t/link.sh") || fail "the SETUP 3.6 commands do not run in $s"
  ln -s nowhere "$h/.claude/skills/gone"
  (cd "$h" && "$s" -e "$t/link.sh") || fail "the SETUP 3.6 commands cannot run twice in $s"
  [ ! -L "$h/.claude/skills/gone" ] || fail "SETUP 3.6 left a dead link in $s"
  [ -e "$h/.claude/skills/wrap-up/SKILL.md" ] || fail "SETUP 3.6 did not link the skills in $s"
done
[ -z "$(find "$h/plugins" -type l)" ] || fail "stray link inside plugins/"
git init -q -b main "$h"; git -C "$h" add -A
git -C "$h" -c user.name=t -c user.email=t@example.invalid commit -q -m 'Set up home repo'

# The git guard, from inside the new home repo (SETUP step 3.8).
sh "$h/scripts/guard.test.sh"
# Both ways in point at the same script: the home repo's settings and the plugin's own hook.
root="$h/plugins/devhome"
for c in "$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$h/.claude/settings.json")" "$(jq -r '.hooks.PreToolUse[0].hooks[0].command' "$root/hooks/hooks.json")"; do
  if printf '{"tool_input":{"command":"git push origin main --force"}}' | CLAUDE_PROJECT_DIR="$h" CLAUDE_PLUGIN_ROOT="$root" sh -c "$c" 2>/dev/null; then fail "guard hook does not block: $c"; fi
  printf '{"tool_input":{"command":"git status"}}' | CLAUDE_PROJECT_DIR="$h" CLAUDE_PLUGIN_ROOT="$root" sh -c "$c" || fail "guard hook blocks a safe command: $c"
done

# Docs name skills, never a path under plugins/devhome/skills/: starter copies disappear once their full plugin is installed.
paths=$(grep -rn 'plugins/devhome/skills/[a-z<]' "$h" --include='*.md' | grep -v "^$h/plugins/devhome/skills/" || true)
[ -z "$paths" ] || fail "doc points into plugins/devhome/skills/ (name the skill instead): $paths"

# Every skill is complete (SKILL.md whose name matches its folder) and is either our own or in a bundled set;
# every bundled skill is present, and every set has its license text.
for d in "$h"/plugins/devhome/skills/*/; do
  s=$(basename "$d")
  grep -q "^name: \"\{0,1\}$s\"\{0,1\} *\$" "$d/SKILL.md" || fail "skill $s: SKILL.md missing or name does not match"
  case " $own " in *" $s "*) continue ;; esac
  printf '%s\n' "$bundled" | grep -qx "$s" || fail "skill $s: not ours and not in skills.sources.json"
done
for s in $bundled; do [ -f "$h/plugins/devhome/skills/$s/SKILL.md" ] || fail "bundled skill $s missing"; done
for set in $(jq -r '.sets[].set' "$src"); do
  grep -A6 "^## $set\$" "$h/plugins/devhome/THIRD-PARTY-LICENSES.md" | grep -q '^MIT License' || fail "no MIT license text for $set"
done
node --check "$h/plugins/devhome/skills/verify-site/scripts/verify.mjs" || fail "verify-site script does not parse"
node "$h/plugins/devhome/skills/verify-site/scripts/verify.mjs" selftest --repo "$h" || fail "verify-site selftest"
# verify-site launch fails fast: a start command without {port} on a taken port, and a start command that exits.
vs="$h/plugins/devhome/skills/verify-site/scripts/verify.mjs"; site="$t/site"; mkdir -p "$site/docs/agents"; git init -q "$site"; git -C "$site" -c user.name=t -c user.email=t@example.invalid commit -q --allow-empty -m init
# shellcheck disable=SC2016 # literal backticks, nothing to expand
vcfg() { printf '```json\n{"start": "%s", "port": %s, "pages": {"home": "/"}}\n```\n' "$1" "$2" > "$site/docs/agents/verify.md"; }
node -e 'const s=require("net").createServer().listen(0,"127.0.0.1",()=>console.log(s.address().port))' > "$t/port" & held=$!
while [ ! -s "$t/port" ]; do sleep 0.1; done; p=$(cat "$t/port")
vcfg "node server.js" "$p"; if node "$vs" launch --repo "$site" > "$t/vs.out" 2>&1; then fail "launch without {port} on a taken port came up"; fi
grep -q 'has no {port}' "$t/vs.out" || { cat "$t/vs.out"; fail "launch without {port}: no clear message"; }
kill "$held"; wait "$held" 2>/dev/null || true
vcfg "echo boom; exit 3 # {port}" "$p"; if node "$vs" launch --repo "$site" > "$t/vs.out" 2>&1; then fail "launch of an exiting start command came up"; fi
if ! grep -q 'exited (code 3)' "$t/vs.out" || ! grep -q boom "$t/vs.out"; then cat "$t/vs.out"; fail "launch did not report the exit and log"; fi
vsstate=$(node -e 'console.log(require("path").join(require("os").tmpdir(),"verify-site"))')
[ ! -e "$vsstate/$p" ] || fail "a failed launch left its state folder behind"
node "$vs" cleanup --repo "$site" > /dev/null
# A server on the IPv6 wildcard holds the port: launch must see it as taken and start the site on another port.
echo 'require("http").createServer((q,r)=>r.end("site")).listen(Number(process.argv[2]),"127.0.0.1")' > "$site/server.js"
node -e 'const s=require("http").createServer((q,r)=>r.end("squatter"));s.on("error",()=>{console.log("skip");});s.listen(0,"::",()=>console.log(s.address().port))' > "$t/port6" & held=$!
while [ ! -s "$t/port6" ]; do sleep 0.1; done; p6=$(cat "$t/port6")
if [ "$p6" != skip ]; then
  vcfg "node server.js {port}" "$p6"; node "$vs" launch --repo "$site" > "$t/vs.out" 2>&1 || { cat "$t/vs.out"; fail "launch next to an IPv6 squatter failed"; }
  grep -q "port $p6 is taken" "$t/vs.out" || { cat "$t/vs.out"; fail "launch did not see the IPv6 squatter on $p6"; }
  node "$vs" cleanup --repo "$site" > /dev/null
fi
kill "$held"; wait "$held" 2>/dev/null || true

# Every file the rules point to exists.
# shellcheck disable=SC2016 # literal backticks in the pattern, nothing to expand
for f in $(grep -oh '`[A-Za-z/.-]*\.md`' "$h/AGENTS.md" "$h/docs/how-it-works.md" "$h/CODING-STANDARDS.md" | tr -d '`' | sort -u); do
  case "$f" in docs/agents/*|wiki/*/*|index.md|decisions.md) continue ;; esac  # written per repo later
  [ -e "$h/$f" ] || [ -e "$h/wiki/$f" ] || fail "referenced file missing: $f"
done

# SETUP step 3.3: taking out the starter copies of a set that is installed as its own plugin. The commands come from SETUP.md itself.
c="$t/noset"; cp -R "$h" "$c"
# shellcheck disable=SC2016 # literal backticks, nothing to expand
sed -n '/^   f=plugins/,/```/p' "$kit/SETUP.md" | sed -e '/```/d' -e 's/^   //' -e 's/<set>/pstack/' > "$t/noset.sh"
(cd "$c" && "$(command -v zsh || command -v sh)" -e "$t/noset.sh") || fail "the SETUP 3.3 commands do not run"
[ "$(jq -r '.sets[] | select(.set == "pstack") | .skills | length' "$c/plugins/devhome/skills.sources.json")" = 0 ] || fail "SETUP 3.3 did not empty the set"
[ ! -e "$c/plugins/devhome/skills/typescript-best-practices" ] || fail "SETUP 3.3 left a starter copy"
[ -e "$c/plugins/devhome/skills/triage" ] || fail "SETUP 3.3 removed another set's skill"

# What SETUP.md and README.md point to exists.
grep -q '^## Day to day' "$h/docs/how-it-works.md" || fail "SETUP step 5 needs the Day to day table"
grep -q '^## Update' "$kit/SETUP.md" || fail "README points to Update in SETUP.md"
for f in $(grep -oE '\]\((template/[^)]*|LICENSE)\)' "$kit/README.md" | tr -d '])('); do [ -e "$kit/$f" ] || fail "README links to a missing file: $f"; done
grep -oE 'KIT/template/[A-Za-z0-9_./-]+' "$kit/SETUP.md" | sed 's/[.]$//' | sort -u | while IFS= read -r f; do [ -e "$kit/${f#KIT/}" ] || fail "SETUP points to a missing file: $f"; done

# repo-check in the fresh home repo: one pointed repo, not set up yet, must be reported.
git init -q "$t/repos/app"
printf -- '- app (an app): "%s/app". Clone from git@example.com:app.git if missing.\n' "$t/repos" >> "$h/AGENTS.md"
out=$(PLUGINS_JSON=/nonexistent sh "$h/scripts/repo-check.sh" || true)
printf '%s\n' "$out" | grep -q 'NO-AGENTS app' || fail "repo-check missed the new repo: $out"
printf '%s\n' "$out" | grep -q 'NO-LINK' && fail "skills not linked: $out"
printf '%s\n' "$out" | grep -q 'NO-CI home' && fail "home repo has no CI: $out"

echo "kit test: ok"
