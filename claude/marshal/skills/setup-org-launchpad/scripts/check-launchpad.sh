#!/usr/bin/env bash
# check-launchpad.sh — validate a generated launchpad repo before it is pushed.
#
# Usage: check-launchpad.sh <launchpad-dir> [--scan <scan-dir>] [--remote <org>]
#   --remote <org>  also check that backticked cross-repo paths (`repo/path/to/doc.md`, where
#                   repo is a catalog repo) exist on GitHub (gh api GETs only).
#
# Fails (exit 1) on: missing router or CLAUDE.md link, YAML that does not parse, relative links
# that do not resolve, leftover {{PLACEHOLDERS}}, secret-looking strings, catalog repos that
# are not in the org scan. Warns on: TODO and unverified counts (expected, listed for review).
set -uo pipefail

LAUNCHPAD="${1:?usage: check-launchpad.sh <launchpad-dir> [--scan <scan-dir>]}"
SCAN=""
REMOTE=""
shift
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] && [ -n "$2" ] || { echo "$1 needs a value" >&2; exit 2; }
  case "$1" in
    --scan) SCAN="$(cd "$2" 2>/dev/null && pwd)" || { echo "--scan: no directory $2" >&2; exit 2; }; shift 2 ;;
    --remote) REMOTE="$2"; shift 2 ;;
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
done
cd "$LAUNCHPAD" || exit 1

FAIL=0
fail() { echo "FAIL  $*"; FAIL=1; }
ok()   { echo "ok    $*"; }
warn() { echo "note  $*"; }

# Markdown files of the launchpad, minus the authoring templates that keep their placeholders.
MD=$(find . -name '*.md' -not -path './.git/*' -not -name '_TEMPLATE.md' | sort)

# 1. Router and its CLAUDE.md twin.
[ -f AGENTS.md ] && ok "AGENTS.md present" || fail "AGENTS.md missing"
if [ -L CLAUDE.md ] && [ "$(readlink CLAUDE.md)" = "AGENTS.md" ]; then ok "CLAUDE.md -> AGENTS.md"
elif [ -f CLAUDE.md ]; then warn "CLAUDE.md is a file, not a symlink to AGENTS.md (fine on Windows; keep them identical)"
else fail "CLAUDE.md missing"; fi
for f in README.md map.md catalog/repos.yaml skills/README.md handoff/README.md \
         .claude/skills/route-task/SKILL.md .claude/skills/wrap-up/SKILL.md \
         .claude/skills/refresh-launchpad/SKILL.md .claude/skills/refresh-launchpad/scan-org.sh \
         .claude/skills/refresh-launchpad/check-launchpad.sh; do
  [ -e "$f" ] || fail "$f missing"
done

# 2. YAML parses.
yaml_ok() {
  if python3 -c 'import yaml' 2>/dev/null; then python3 -c 'import sys,yaml; yaml.safe_load(open(sys.argv[1]))' "$1"
  elif command -v ruby >/dev/null; then ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$1"
  elif command -v yq >/dev/null; then yq '.' "$1" >/dev/null
  else return 2; fi
}
for y in $(find catalog -name '*.y*ml' 2>/dev/null); do
  yaml_ok "$y" >/dev/null 2>&1; rc=$?
  case $rc in 0) ok "$y parses" ;; 2) warn "no YAML parser (python3-yaml/ruby/yq); $y not checked" ;; *) fail "$y does not parse"; [ "$y" = catalog/repos.yaml ] && REPOS_BAD=1 ;; esac
done

# 3. Relative links resolve.
# Reads names line by line (names may hold spaces) and drops fenced code blocks (examples).
printf '%s\n' "$MD" | while IFS= read -r f; do
  [ -n "$f" ] || continue
  dir=$(dirname "$f")
  # [text](target) — skip URLs, mailto and pure anchors; strip #anchor and optional "title".
  awk '/^[[:space:]]*```/ {fence = !fence; next} !fence' "$f" | grep -oE '\]\([^)]+\)' | sed -E 's/^\]\(//; s/\)$//; s/[[:space:]].*$//' | while read -r t; do
    case "$t" in http://*|https://*|mailto:*|\#*|'') continue ;; esac
    p="${t%%#*}"
    [ -e "$dir/$p" ] || { echo "FAIL  broken link in $f: $t"; }
  done
done > .check-links.tmp
if [ -s .check-links.tmp ]; then cat .check-links.tmp; FAIL=1; else ok "relative links resolve"; fi
rm -f .check-links.tmp

# 4. No leftover placeholders.
LEFT=$(grep -rn --exclude='_TEMPLATE.md' --exclude='check-launchpad.sh' --exclude='scan-org.sh' --exclude-dir=.git -E '\{\{[A-Z_]+[^}]*\}\}' . 2>/dev/null)
[ -z "$LEFT" ] && ok "no {{PLACEHOLDERS}} left" || { echo "$LEFT" | head -20; fail "placeholders left"; }

# 5. Secret-looking strings.
SECRETS=$(grep -rnI --exclude-dir=.git -E \
  'AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|xox[abprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9_-]{24,}|AIza[0-9A-Za-z_-]{35}|glpat-[A-Za-z0-9_-]{20,}' \
  . 2>/dev/null | grep -v -e 'scan-org.sh' -e 'check-launchpad.sh')
[ -z "$SECRETS" ] && ok "no secret-looking strings" || { echo "$SECRETS" | cut -c1-120; fail "secret-looking strings found"; }

# Catalog repo names, from the repos: list only (not out_of_scope).
catalog_names() {
  if python3 -c 'import yaml' 2>/dev/null; then
    python3 -c 'import yaml; d=yaml.safe_load(open("catalog/repos.yaml")) or {}; print("\n".join(r["name"] for r in (d.get("repos") or []) if isinstance(r, dict) and r.get("name")))'
  else
    awk '/^repos:/ {on=1; next} /^[a-z_]+:/ {on=0} on && /^[[:space:]]*-[[:space:]]*name:/ {sub(/.*name:[[:space:]]*/, ""); sub(/[[:space:]]*#.*$/, ""); gsub(/"/, ""); print}' catalog/repos.yaml
  fi
}
NAMES=""
if [ "${REPOS_BAD:-0}" = 1 ]; then
  fail "catalog checks skipped: fix catalog/repos.yaml first (the checks below need its repo list)"
else
  NAMES=$(catalog_names)
  [ -n "$NAMES" ] || fail "catalog/repos.yaml lists no repos"
fi

# 6. Catalog repos exist in the org scan.
if [ -n "$NAMES" ] && [ -n "$SCAN" ] && [ -f "$SCAN/org.json" ]; then
  MISSING=""
  for n in $NAMES; do
    jq -e --arg n "$n" '.repos[] | select(.name == $n)' "$SCAN/org.json" >/dev/null || MISSING+="$n "
  done
  [ -z "$MISSING" ] && ok "every catalog repo exists in the org" || fail "catalog repos not in the org scan: $MISSING"
fi

# 7. Backticked cross-repo paths resolve on GitHub (`repo/path`), only with --remote.
if [ -n "$NAMES" ] && [ -n "$REMOTE" ]; then
  # `.github` is skipped: the org repo of that name clashes with every repo's .github/ folder.
  RE=$(printf '%s\n' "$NAMES" | grep -vx '\.github' | sed 's/\./\\./g' | paste -sd'|' -)
  REFS=""
  [ -n "$RE" ] && REFS=$(printf '%s\n' "$MD" | while IFS= read -r f; do [ -n "$f" ] && grep -ohE "\`($RE)/[A-Za-z0-9._/-]+\`" "$f"; done | tr -d '`' | sed -E 's#[/:]+$##' | sort -u)
  BADR=""
  CHECKED=0
  for r in $REFS; do
    repo="${r%%/*}"; path="${r#*/}"
    # Only file-like paths: skip `org/repo` slugs and bare one-word mentions (`docs/setup`),
    # which is what a repo named like the org or like a folder would otherwise turn into.
    case "$path" in */*|*.*) ;; *) continue ;; esac
    [ "$repo" = "$REMOTE" ] && printf '%s\n' $NAMES | grep -Fqx -- "${path%%/*}" && continue
    CHECKED=$((CHECKED + 1))
    gh api "repos/$REMOTE/$repo/contents/$path" --silent 2>/dev/null || BADR+="$r "
  done
  N=$CHECKED
  [ -z "$BADR" ] && ok "$N cross-repo paths exist on GitHub" || fail "cross-repo paths not found: $BADR"
fi

# 8. Open items, for the person to review (not failures). Convention: catalog entries list
# inferred fields under `unverified:`; markdown marks an inferred statement with "(verify)".
V=$( { grep -rhE '^[[:space:]]*unverified:' catalog 2>/dev/null | grep -v '^[[:space:]]*#'; \
       grep -rhF '(verify)' --include='*.md' --exclude='_TEMPLATE.md' --exclude-dir=.git --exclude-dir=.claude . 2>/dev/null | grep -vF '`(verify)`'; } | wc -l)
T=$( { grep -rhE 'TODO:' catalog 2>/dev/null | grep -vE '^[[:space:]]*#'; \
       grep -rhE 'TODO:' --include='*.md' --exclude='_TEMPLATE.md' --exclude-dir=.git --exclude-dir=.claude . 2>/dev/null; } | wc -l)
warn "$V unverified items and $T TODOs to review"

[ $FAIL -eq 0 ] && echo "PASS" || { echo "FAILED"; exit 1; }
