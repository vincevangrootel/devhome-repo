#!/bin/sh
# Fetch the latest third-party skill sets listed in plugins/home/skills.sources.json,
# stage them, and show what would change. Writes nothing in the home repo.
#
#   sh scripts/update-skills.sh                 stage and review (read-only)
#   sh scripts/update-skills.sh --apply <stage> apply exactly what was reviewed
#
# The agent reads the review (summary, risk lines, full diff) and reports it; the user
# approves; only then is --apply run, on the same stage folder, so nothing unreviewed lands.
# Needs git and jq. Override for tests: SOURCES (path of the sources file).
set -eu
home=$(cd "$(dirname "$0")/.." && pwd)
plugin="$home/plugins/home"
src="${SOURCES:-$plugin/skills.sources.json}"
dest="$plugin/skills"
die() { echo "update-skills: $*" >&2; exit 1; }
command -v jq >/dev/null || die "needs jq"
[ -f "$src" ] || die "no sources file: $src"

if [ "${1:-}" = --apply ]; then
  stage=${2:-}
  [ -n "$stage" ] && [ -f "$stage/sources.json" ] && [ -d "$stage/skills" ] || die "usage: --apply <stage folder from a review run>"
  # Drop every skill the old record owned, then copy in the reviewed set.
  for s in $(jq -r '.sets[].skills[]?' "$src"); do rm -rf "${dest:?}/$s"; done
  cp -R "$stage/skills/." "$dest/"
  cp "$stage/sources.json" "$src"
  cp "$stage/LICENSES.md" "$plugin/THIRD-PARTY-LICENSES.md"
  if [ -d "$home/.claude/skills" ]; then
    (cd "$home/.claude/skills"
     for l in *; do if [ -L "$l" ] && [ ! -e "$l" ]; then rm "$l"; fi; done
     for d in ../../plugins/home/skills/*/; do s=$(basename "$d"); [ -e "$s" ] || ln -s "../../plugins/home/skills/$s" "$s"; done)
  fi
  echo "applied. Next: update docs/skills.md if skills were added or removed, bump the version in plugins/home/.claude-plugin/plugin.json, commit."
  exit 0
fi
[ $# -eq 0 ] || die "usage: update-skills.sh [--apply <stage>]"

stage=$(mktemp -d "${TMPDIR:-/tmp}/update-skills.XXXXXX")
mkdir "$stage/skills" "$stage/current" "$stage/src"
cp "$src" "$stage/sources.json"
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
printf '# Third-party licenses\n\nThe skill sets in `skills/` listed in `skills.sources.json` are copies of the work below, each under its own license.\n' > "$stage/LICENSES.md"
today=$(date +%Y-%m-%d)

n=$(jq '.sets | length' "$src"); i=0
while [ "$i" -lt "$n" ]; do
  set=$(jq -r ".sets[$i].set" "$src"); repo=$(jq -r ".sets[$i].repo" "$src"); branch=$(jq -r ".sets[$i].branch" "$src")
  git clone -q --depth 1 --branch "$branch" "$repo" "$stage/src/$set" || die "could not fetch $set from $repo"
  commit=$(git -C "$stage/src/$set" rev-parse HEAD)
  lic="$stage/src/$set/$(jq -r ".sets[$i].license_file" "$src")"
  grep -q '^MIT License' "$lic" 2>/dev/null || die "$set: license is no longer MIT ($lic); stop and ask the user"
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
  printf '\n## %s\n\nFrom %s, branch %s, commit %s.\n\n```\n%s\n```\n' "$set" "$repo" "$branch" "$commit" "$(cat "$lic")" >> "$stage/LICENSES.md"
  names=""
  for p in $(jq -r ".sets[$i].paths[]" "$src"); do
    for d in "$stage/src/$set/$p"/*/; do
      [ -f "$d/SKILL.md" ] || continue
      s=$(basename "$d")
      t=$(jq -r --arg s "$s" ".sets[$i].rename[\$s] // \$s" "$src")
      [ -e "$stage/skills/$t" ] && die "two skills named $t; add a rename for $set in $src"
      cp -R "$d" "$stage/skills/$t"
      rm -rf "$stage/skills/$t/.git"
      if [ "$t" != "$s" ]; then
        sed "s/^name: *$s *\$/name: $t/" "$stage/skills/$t/SKILL.md" > "$stage/skills/$t/SKILL.md.tmp"
        mv "$stage/skills/$t/SKILL.md.tmp" "$stage/skills/$t/SKILL.md"
      fi
      names="$names $t"
    done
  done
  # shellcheck disable=SC2086 # names is a space-separated list on purpose
  jq --argjson i "$i" --arg c "$commit" --arg d "$today" \
    '.sets[$i].commit = $c | .sets[$i].fetched = $d | .sets[$i].skills = $ARGS.positional' \
    --args $names < "$stage/sources.json" > "$stage/sources.tmp"
  mv "$stage/sources.tmp" "$stage/sources.json"
  i=$((i + 1))
done

# A skill in a set must not overwrite one of the home repo's own skills.
for d in "$stage/skills"/*/; do
  s=$(basename "$d")
  if [ -d "$dest/$s" ] && ! jq -e --arg s "$s" '[.sets[].skills[]?] | index($s)' "$src" >/dev/null; then
    die "$s would overwrite the home repo's own skill; add a rename"
  fi
done
for s in $(jq -r '.sets[].skills[]?' "$src"); do if [ -d "$dest/$s" ]; then cp -R "$dest/$s" "$stage/current/$s"; fi; done

(cd "$stage" && diff -ruN current skills > changes.diff) || true
echo "== skill sets"
jq -r '.sets[] | "\(.set): \(.skills | length) skills, commit \(.commit[0:8]), \(.repo)"' "$stage/sources.json"
echo "== per skill"
new=0; gone=0; changed=0
for d in "$stage/skills"/*/; do
  s=$(basename "$d")
  if [ ! -d "$stage/current/$s" ]; then echo "new      $s"; new=$((new + 1))
  elif ! diff -rq "$stage/current/$s" "$d" >/dev/null; then echo "changed  $s ($(diff -rq "$stage/current/$s" "$d" | wc -l | tr -d ' ') files)"; changed=$((changed + 1))
  fi
done
for d in "$stage/current"/*/; do
  [ -d "$d" ] || continue
  s=$(basename "$d"); if [ ! -d "$stage/skills/$s" ]; then echo "removed  $s"; gone=$((gone + 1)); fi
done
echo "== $new new, $changed changed, $gone removed"
echo "== lines to read first (added lines that run code, reach the network, or handle secrets)"
risky=$(grep -n -E '^\+.*(curl |wget |fetch\(|https?://|eval |base64|exec\(|child_process|ssh |\.env|token|password|secret|rm -rf|chmod |\| *sh)' "$stage/changes.diff" | cut -c1-200 | head -60)
echo "${risky:-(none)}"
echo "== full diff: $stage/changes.diff ($(wc -l < "$stage/changes.diff" | tr -d ' ') lines)"
if [ "$new$changed$gone" = 000 ]; then echo "Nothing to update. Nothing was written."; else echo "Nothing was written. After review and the user's yes: sh scripts/update-skills.sh --apply $stage"; fi
