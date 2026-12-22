#!/bin/sh
# Self-test for update-skills.sh against a local fake upstream (no network).
# Proves: only the listed (bundled) skills are fetched, a review run writes nothing,
# --apply lands exactly the reviewed stage, and the script refuses a non-MIT license.
# Run: sh scripts/update-skills.test.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
fail() { echo "FAIL: $*"; exit 1; }
export TMPDIR="$t"  # stage folders land in the throwaway folder
g() { d=$1; shift; git -C "$d" -c user.name=t -c user.email=t@example.invalid "$@"; }
skill() { mkdir -p "$t/up/skills/$1"; printf -- '---\nname: %s\n---\n%s\n' "$1" "$2" > "$t/up/skills/$1/SKILL.md"; }

# Fake upstream: three skills, MIT; the home repo bundles only a and b.
git init -q -b main "$t/up"
printf 'MIT License\n\nCopyright (c) test\n' > "$t/up/LICENSE"
skill a "first"; skill b "second"; skill x "not bundled"
g "$t/up" add -A; g "$t/up" commit -qm one

# Fake home repo with one skill of its own.
h="$t/home"; mkdir -p "$h/scripts" "$h/plugins/devhome/skills/mine" "$h/.claude/skills"
cp "$here/update-skills.sh" "$h/scripts/"
printf -- '---\nname: mine\n---\n' > "$h/plugins/devhome/skills/mine/SKILL.md"
cat > "$h/plugins/devhome/skills.sources.json" <<EOF
{"sets":[{"set":"up","repo":"$t/up","branch":"main","paths":["skills"],"license_file":"LICENSE","skills":["a","b"]}]}
EOF
snap() { (cd "$h" && find . -type f -exec cksum {} + | sort); }
review() { sh "$h/scripts/update-skills.sh" > "$t/out" 2>&1; stage=$(sed -n 's/.*--apply //p' "$t/out"); }
has() { grep -q "$1" "$t/out" || { cat "$t/out"; fail "expected '$1'"; }; }

before=$(snap); review
has '== 2 new, 0 changed, 0 removed'; has '^new      a'
[ "$(snap)" = "$before" ] || fail "review run wrote into the home repo"

sh "$h/scripts/update-skills.sh" --apply "$stage" > /dev/null
if [ ! -f "$h/plugins/devhome/skills/a/SKILL.md" ] || [ ! -f "$h/plugins/devhome/skills/b/SKILL.md" ]; then fail "apply did not land a and b"; fi
[ ! -e "$h/plugins/devhome/skills/x" ] || fail "apply fetched x, which is not bundled"
[ -f "$h/plugins/devhome/skills/mine/SKILL.md" ] || fail "apply removed an own skill"
[ -L "$h/.claude/skills/a" ] || fail "apply did not link a"
jq -e '.sets[0].skills == ["a","b"] and (.sets[0].commit | length) == 40' "$h/plugins/devhome/skills.sources.json" >/dev/null || fail "sources not recorded"
grep -q 'MIT License' "$h/plugins/devhome/THIRD-PARTY-LICENSES.md" || fail "license text not kept"

# Upstream moves on: a changes, b goes, c arrives (not bundled). The review shows a and b only and writes nothing.
skill a "first, changed"; echo 'echo hi' > "$t/up/skills/a/run.sh"; rm -r "$t/up/skills/b"; skill c "third"
g "$t/up" add -A; g "$t/up" commit -qm two
before=$(snap); review
has '^changed  a'; has '^removed  b'; has '== 0 new, 1 changed, 1 removed'; has '^a/run.sh (1 lines)'
[ "$(snap)" = "$before" ] || fail "second review run wrote into the home repo"
sh "$h/scripts/update-skills.sh" --apply "$stage" > /dev/null
if [ -e "$h/plugins/devhome/skills/b" ] || [ -e "$h/.claude/skills/b" ]; then fail "removed skill b or its link is still there"; fi
grep -q 'changed' "$h/plugins/devhome/skills/a/SKILL.md" || fail "a not updated"
[ ! -e "$h/plugins/devhome/skills/c" ] || fail "apply fetched c, which is not bundled"
jq -e '.sets[0].skills == ["a"]' "$h/plugins/devhome/skills.sources.json" >/dev/null || fail "removed skill b still listed"

# Nothing new upstream: the review says so and leaves no stage folder behind.
mkdir "$t/tmp"; TMPDIR="$t/tmp" sh "$h/scripts/update-skills.sh" > "$t/out" 2>&1
has "Nothing to update"; [ -z "$(ls "$t/tmp")" ] || fail "stage folder left behind with nothing to update"

# Every set emptied (all starter copies removed for full plugins): still nothing to update, no stage left.
jq '.sets[0].skills = [] | .sets[0].repo = "/nonexistent/upstream"' "$h/plugins/devhome/skills.sources.json" > "$t/s.json" && mv "$t/s.json" "$h/plugins/devhome/skills.sources.json"
rm -rf "$t/tmp"; mkdir "$t/tmp"; TMPDIR="$t/tmp" sh "$h/scripts/update-skills.sh" > "$t/out" 2>&1 || { cat "$t/out"; fail "a set with no skills was fetched"; }
has "Nothing to update"; [ -z "$(ls "$t/tmp")" ] || fail "stage folder left behind with every set empty"  # the bad repo URL proves no fetch
jq --arg r "$t/up" '.sets[0].skills = ["a"] | .sets[0].repo = $r' "$h/plugins/devhome/skills.sources.json" > "$t/s.json" && mv "$t/s.json" "$h/plugins/devhome/skills.sources.json"

# Refusal: a license that is not MIT. Nothing written.
printf 'Some Other License\n' > "$t/up/LICENSE"; g "$t/up" commit -qam three
before=$(snap); review || true
has 'no longer MIT'; [ "$(snap)" = "$before" ] || fail "non-MIT run wrote"

echo "update-skills self-test: ok"
