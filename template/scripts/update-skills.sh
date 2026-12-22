#!/bin/sh
# Fetch the latest version of the third-party starter skills listed in
# plugins/devhome/skills.sources.json (only the skills each set bundles), stage them,
# and show what would change. Writes nothing in the home repo.
#
#   sh scripts/update-skills.sh                 stage and review (read-only)
#   sh scripts/update-skills.sh --apply <stage> apply exactly what was reviewed
#
# The agent reads the review (summary, risk lines, full diff) and reports it; the user
# approves; only then is --apply run, on the same stage folder, so nothing unreviewed lands.
# Needs git and jq. Override for tests: SOURCES (path of the sources file).
set -eu
home=$(cd "$(dirname "$0")/.." && pwd)
plugin="$home/plugins/devhome"
src="${SOURCES:-$plugin/skills.sources.json}"
dest="$plugin/skills"
die() { echo "update-skills: $*" >&2; exit 1; }
command -v jq >/dev/null || die "needs jq"
[ -f "$src" ] || die "no sources file: $src"

if [ "${1:-}" = --apply ]; then
  stage=${2:-}
  if [ -z "$stage" ] || [ ! -f "$stage/sources.json" ] || [ ! -d "$stage/skills" ]; then die "usage: --apply <stage folder from a review run>"; fi
  # Drop every skill the old record owned, then copy in the reviewed set.
  for s in $(jq -r '.sets[].skills[]?' "$src"); do rm -rf "${dest:?}/$s"; done
  cp -R "$stage/skills/." "$dest/"
  cp "$stage/sources.json" "$src"
  cp "$stage/LICENSES.md" "$plugin/THIRD-PARTY-LICENSES.md"
  if [ -d "$home/.claude/skills" ]; then
    (cd "$home/.claude/skills"
     for l in *; do if [ -L "$l" ] && [ ! -e "$l" ]; then rm "$l"; fi; done
     for d in ../../plugins/devhome/skills/*/; do s=$(basename "$d"); [ -e "$s" ] || ln -s "../../plugins/devhome/skills/$s" "$s"; done)
  fi
  rm -rf "$stage"
  echo "applied. Next: update docs/skills.md if skills were added or removed, bump the version in plugins/devhome/.claude-plugin/plugin.json, commit."
  exit 0
fi
[ $# -eq 0 ] || die "usage: update-skills.sh [--apply <stage>]"

stage=$(mktemp -d "${TMPDIR:-/tmp}/update-skills.XXXXXX")
keep=0; trap '[ "$keep" = 1 ] || rm -rf "$stage"' EXIT
mkdir "$stage/skills" "$stage/current" "$stage/src"
cp "$src" "$stage/sources.json"
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
printf '# Third-party licenses\n\nThe skill sets in `skills/` listed in `skills.sources.json` are copies of the work below, each under its own license.\n' > "$stage/LICENSES.md"
today=$(date +%Y-%m-%d)

n=$(jq '.sets | length' "$src"); i=0
while [ "$i" -lt "$n" ]; do
  # A set with no bundled skills (all removed for the full plugin) needs no fetch.
  if [ "$(jq ".sets[$i].skills | length" "$src")" = 0 ]; then i=$((i + 1)); continue; fi
  set=$(jq -r ".sets[$i].set" "$src"); repo=$(jq -r ".sets[$i].repo" "$src"); branch=$(jq -r ".sets[$i].branch" "$src")
  git clone -q --depth 1 --branch "$branch" "$repo" "$stage/src/$set" || die "could not fetch $set from $repo"
  commit=$(git -C "$stage/src/$set" rev-parse HEAD)
  lic="$stage/src/$set/$(jq -r ".sets[$i].license_file" "$src")"
  grep -q '^MIT License' "$lic" 2>/dev/null || die "$set: license is no longer MIT ($lic); stop and ask the user"
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
  printf '\n## %s\n\nFrom %s, branch %s, commit %s.\n\n```\n%s\n```\n' "$set" "$repo" "$branch" "$commit" "$(cat "$lic")" >> "$stage/LICENSES.md"
  # Only the skills this set bundles (its "skills" list); each is looked up under the set's paths.
  # A listed skill that is gone upstream shows as removed and drops off the list.
  names=""
  for s in $(jq -r ".sets[$i].skills[]" "$src"); do
    for p in $(jq -r ".sets[$i].paths[]" "$src"); do
      d="$stage/src/$set/$p/$s"
      [ -f "$d/SKILL.md" ] || continue
      [ -e "$stage/skills/$s" ] && die "two skills named $s in the bundled sets; bundle only one of them"
      cp -R "$d" "$stage/skills/$s"
      rm -rf "$stage/skills/$s/.git"
      names="$names $s"
      break
    done
  done
  # shellcheck disable=SC2086 # names is a space-separated list on purpose
  jq --argjson i "$i" --arg c "$commit" --arg d "$today" \
    '.sets[$i].commit = $c | .sets[$i].fetched = $d | .sets[$i].skills = $ARGS.positional' \
    --args $names < "$stage/sources.json" > "$stage/sources.tmp"
  mv "$stage/sources.tmp" "$stage/sources.json"
  i=$((i + 1))
done

for s in $(jq -r '.sets[].skills[]?' "$src"); do if [ -d "$dest/$s" ]; then cp -R "$dest/$s" "$stage/current/$s"; fi; done

(cd "$stage" && diff -ruN current skills > changes.diff) || true
echo "== skill sets"
jq -r '.sets[] | "\(.set): \(.skills | length) skills, commit \(.commit[0:8]), \(.repo)"' "$stage/sources.json"
echo "== per skill"
new=0; gone=0; changed=0
for d in "$stage/skills"/*/; do
  [ -d "$d" ] || continue  # no skills staged: the glob stays literal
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
echo "== new scripts (read each one in full)"
scripts=$(cd "$stage/skills" && find . -type f \( -name '*.sh' -o -name '*.py' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.ts' -o -perm -100 \) |
  while IFS= read -r f; do [ -e "$stage/current/$f" ] || echo "${f#./} ($(wc -l < "$f" | tr -d ' ') lines)"; done)
echo "${scripts:-(none)}"
if [ "$new$changed$gone" = 000 ]; then echo "Nothing to update. Nothing was written."; else keep=1; echo "== full diff: $stage/changes.diff ($(wc -l < "$stage/changes.diff" | tr -d ' ') lines)"; echo "Nothing was written. After review and the user's yes: sh scripts/update-skills.sh --apply $stage"; fi
