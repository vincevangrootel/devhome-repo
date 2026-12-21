#!/bin/sh
# Read-only drift check for every repo pointed to in the home repo's AGENTS.md,
# and for the devhome plugin itself. Prints one line per finding: CODE where: detail.
# Exit 1 if any finding. Never changes anything. The only network use is the label
# check through gh, skipped when gh is missing or offline.
# Overrides for tests: HOME_REPO, REPOS, PLUGINS_JSON.

HOME_REPO="${HOME_REPO:-$(cd "$(dirname "$0")/.." && pwd)}"
repos_default='{{REPOS}}'  # filled in at setup; kept apart because "}" would end ${...:-...}
REPOS="${REPOS:-$repos_default}"
PLUGINS_JSON="${PLUGINS_JSON:-$HOME/.claude/plugins/installed_plugins.json}"
PLUGIN="$HOME_REPO/plugins/devhome"

LABELS="needs-triage needs-info ready-for-agent ready-for-human wontfix"

say() { printf '%s\n' "$1"; }

# ci_check <repo> <label>: a repo with code runs CI on pull requests, or says why not.
ci_check() {
  [ -n "$(git -C "$1" ls-files -- '*.sh' '*.py' '*.js' '*.mjs' '*.ts' '*.tsx' '*.go' '*.rs' '*.swift' '*.rb' 2>/dev/null | head -1)" ] || return 0
  grep -qs 'pull_request' "$1"/.github/workflows/*.yml "$1"/.github/workflows/*.yaml && return 0
  grep -qs '^CI exception:' "$1/AGENTS.md" && return 0
  say "NO-CI $2: has code but no CI on pull requests"
}

# row <repo> <name>: the value of a "| name | value |" row in docs/agents/repo.md.
row() { sed -n "s/^| *$2 *| *\([^|]*[^| ]\) *|.*/\1/p" "$1/docs/agents/repo.md" 2>/dev/null | head -1; }

run() {
ci_check "$HOME_REPO" home

# Every quoted "<REPOS>/<name>" path in AGENTS.md is a pointed repo.
grep -o "\"$REPOS/[^\"]*\"" "$HOME_REPO/AGENTS.md" | tr -d '"' | grep -v '<' | sort -u |
while IFS= read -r repo; do
  r=$(basename "$repo")
  gitdir=$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) ||
    { say "NO-CLONE $r: $repo"; continue; }
  docs=$(cat "$repo/AGENTS.md" "$repo/CLAUDE.md" 2>/dev/null)
  if [ -z "$docs" ]; then
    say "NO-AGENTS $r: no AGENTS.md or CLAUDE.md"
  else
    printf '%s' "$docs" | grep -q 'docs/agents/' || say "NO-POINTER $r: AGENTS.md has no pointer to docs/agents/"
    printf '%s' "$docs" | grep -q "wiki/$r/" || say "NO-WIKI-POINTER $r: AGENTS.md does not point to the home repo's wiki/$r/"
  fi
  for f in issue-tracker triage-labels domain verify repo; do
    [ -f "$repo/docs/agents/$f.md" ] || say "NO-CONFIG $r: docs/agents/$f.md"
  done
  grep -qs '^\.worktrees' "$gitdir/info/exclude" || say "NO-EXCLUDE $r: .worktrees/ not in .git/info/exclude"
  ci_check "$repo" "$r"
  for p in index decisions; do
    [ -f "$HOME_REPO/wiki/$r/$p.md" ] || say "NO-WIKI $r: no wiki/$r/$p.md in the home repo"
  done
  [ ! -f "$repo/docs/agents/repo.md" ] || [ -n "$(row "$repo" Merge)" ] ||
    say "NO-MERGE $r: docs/agents/repo.md does not say who merges"
  if command -v gh >/dev/null 2>&1 && have=$(cd "$repo" && gh label list --limit 200 --json name --jq '.[].name' 2>/dev/null); then
# shellcheck disable=SC2016 # literal backticks or $, nothing to expand
    want=$(sed -n 's/^| *`[^`]*` *| *`\([^`]*\)` *|.*/\1/p' "$repo/docs/agents/triage-labels.md" 2>/dev/null)
    for l in ${want:-$LABELS}; do
      printf '%s\n' "$have" | grep -qx "$l" || say "NO-LABEL $r: GitHub label $l missing"
    done
  fi
  case "$(row "$repo" Production)" in
    ""|none*) ;;
    *) case "$(row "$repo" Staging)" in ""|none*) say "NO-STAGING $r: has production but no staging in docs/agents/repo.md" ;; esac ;;
  esac
  for d in "$repo"/.claude/skills/*/; do
    s=$(basename "$d")
    [ -f "$d/SKILL.md" ] && [ -d "$PLUGIN/skills/$s" ] &&
      ! grep -qs "^Own copy: $s" "$repo/AGENTS.md" &&
      say "DUPLICATE $r/$s: the devhome plugin already has this skill"
  done
done

# A wiki item about merging a branch or pull request is out of date the moment it is merged.
for f in "$HOME_REPO"/wiki/*/index.md; do
  grep -qsiE '(^|[^a-z])merge .*(claude/|pull request #?[0-9]|PR #?[0-9]|/pull/[0-9])|(claude/|pull request|PR #?[0-9]|/pull/[0-9]).*waits? (for|on) |waiting (for|on) .*(merge|review)|review the open pull requests' "$f" && say "WIKI-MERGE $(basename "$(dirname "$f")"): index.md says a branch or pull request waits for a merge or review; remove that"
done

# A starter skill whose full set is installed as its own plugin loads twice: remove the starter copy.
if [ -f "$PLUGINS_JSON" ] && [ -f "$PLUGIN/skills.sources.json" ]; then
  for p in $(jq -r '.sets[].plugin // empty' "$PLUGIN/skills.sources.json"); do
    jq -e --arg p "$p" '.plugins | keys | any(startswith($p + "@"))' "$PLUGINS_JSON" >/dev/null || continue
    for s in $(jq -r --arg p "$p" '.sets[] | select(.plugin == $p) | .skills[]' "$PLUGIN/skills.sources.json"); do
      [ -d "$PLUGIN/skills/$s" ] && say "DUPLICATE devhome/$s: the $p plugin is installed; remove the starter copy"
    done
  done
fi

# Each plugin skill is linked in .claude/skills so it loads inside the home repo too.
for d in "$PLUGIN"/skills/*/; do
  [ -d "$d" ] || continue
  s=$(basename "$d")
  [ -e "$HOME_REPO/.claude/skills/$s" ] || say "NO-LINK devhome/$s: plugin skill not linked in .claude/skills"
done

# The version moved when a skill changed, and the installed version matches this checkout.
if git -C "$HOME_REPO" rev-parse >/dev/null 2>&1; then
  ts=$(git -C "$HOME_REPO" log -1 --format=%ct -- plugins/devhome/skills)
  tv=$(git -C "$HOME_REPO" log -1 --format=%ct -- plugins/devhome/.claude-plugin/plugin.json)
  [ -n "$ts" ] && [ -n "$tv" ] && [ "$ts" -gt "$tv" ] &&
    say "VERSION devhome: skills changed after the last version bump in plugin.json"
fi
want=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$PLUGIN/.claude-plugin/plugin.json")
if [ -f "$PLUGINS_JSON" ]; then
  # One entry per install: a local or project install has its own version and projectPath.
  jq -r --arg want "$want" '(.plugins["devhome@devhome"] // []) as $all
    | if $all == [] then "NOT-INSTALLED devhome@devhome on this machine"
      else $all[] | select(.version != $want)
        | "OLD-INSTALL devhome@devhome \(.version)\(if .projectPath then " in " + .projectPath else "" end), checkout has \($want)" end' "$PLUGINS_JSON"
fi
}

out=$(run)
count=$(printf '%s' "$out" | grep -c .)
[ -n "$out" ] && printf '%s\n' "$out"
echo "== $count findings"
[ "$count" -eq 0 ]
