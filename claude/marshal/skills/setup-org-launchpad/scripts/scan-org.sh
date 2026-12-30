#!/usr/bin/env bash
# scan-org.sh — read-only inventory of a GitHub organization for building a launchpad repo.
#
# Usage: scan-org.sh <org> <out-dir> [--scope catalog/scope.yaml] [--months N] [--repos a,b]
#                    [--exclude a,b] [--include-archived] [--jobs N]
#   --scope    a scope file (see templates/catalog/scope.yaml):
#                org: acme              # optional; must match <org>
#                active_months: 6       # only repos pushed in this window
#                include_archived: false
#                include: ["*"]         # globs; an exact name (no * or ?) is always in scope
#                exclude: [old-*]       # globs; never read, whatever include says
#              Flags given after --scope override its values; --exclude adds to its list.
#   --repos    exact names only, ignoring the activity window (overrides include)
#   --exclude  globs never read at all (listed in org.json with excluded: true)
#   --list-only  write org.json, print the repos in scope and the excluded ones, then stop
#
# Writes:
#   <out-dir>/org.json            org metadata + the repo list (all repos, with an `active` flag)
#   <out-dir>/repos/<name>.json   per active repo: interesting paths, agent docs, skills,
#                                 workflows, artifact/IaC/env signals, cross-repo references
#   <out-dir>/summary.tsv         one line per active repo, for a quick read
#
# Only GET requests through `gh api`. Never clones, never writes to GitHub.
# Needs: gh (authenticated, read access to the org), jq.
set -euo pipefail

ORG="${1:?usage: scan-org.sh <org> <out-dir> [--months N] [--repos a,b] [--include-archived]}"
OUT="${2:?usage: scan-org.sh <org> <out-dir>}"
shift 2
MONTHS=12
ONLY=""
INCLUDE="*"
EXCLUDE=""
INCLUDE_ARCHIVED=0
JOBS=6
LIST_ONLY=0
ONE=""
need() { [ $# -ge 2 ] && [ -n "$2" ] || { echo "$1 needs a value" >&2; exit 2; }; }
while [ $# -gt 0 ]; do
  case "$1" in --include-archived|--list-only) ;; *) need "$@" ;; esac
  case "$1" in
    --scope)
      [ -f "$2" ] || { echo "--scope: no file $2" >&2; exit 2; }
      # A small reader for the scope file's flat keys and lists (flow [a, b] or block "- a"),
      # so the script needs no YAML library. It prints key=value lines.
      SC=$(awk '
        function clean(v) { sub(/[[:space:]]+#.*$/, "", v); gsub(/^[[:space:]]+|[[:space:]]+$/, "", v); gsub(/^["\x27]|["\x27]$/, "", v); return v }
        /^[[:space:]]*(#|$)/ { next }
        /^[A-Za-z_]+:/ {
          key = $0; sub(/:.*/, "", key); val = $0; sub(/^[^:]*:[[:space:]]*/, "", val); val = clean(val)
          if (val ~ /^\[/) { gsub(/^\[|\]$/, "", val); n = split(val, a, ","); for (i = 1; i <= n; i++) { x = clean(a[i]); if (x != "") print key "=" x } ; key = "" }
          else if (val != "") { print key "=" val; key = "" }
          next }
        /^[[:space:]]*-[[:space:]]*/ && key != "" { v = $0; sub(/^[[:space:]]*-[[:space:]]*/, "", v); v = clean(v); if (v != "") print key "=" v }
      ' "$2")
      SORG=$(printf '%s\n' "$SC" | sed -n 's/^org=//p' | head -1)
      [ -z "$SORG" ] || [ "$SORG" = "$ORG" ] || { echo "--scope is for org $SORG, not $ORG" >&2; exit 2; }
      M=$(printf '%s\n' "$SC" | sed -n 's/^active_months=//p' | head -1); [ -z "$M" ] || MONTHS="$M"
      A=$(printf '%s\n' "$SC" | sed -n 's/^include_archived=//p' | head -1); [ "$A" = true ] && INCLUDE_ARCHIVED=1
      I=$(printf '%s\n' "$SC" | sed -n 's/^include=//p' | paste -sd, -); [ -z "$I" ] || INCLUDE="$I"
      E=$(printf '%s\n' "$SC" | sed -n 's/^exclude=//p' | paste -sd, -); [ -z "$E" ] || EXCLUDE="${EXCLUDE:+$EXCLUDE,}$E"
      shift 2 ;;
    --months) MONTHS="$2"; shift 2 ;;
    --repos) ONLY="$2"; shift 2 ;;
    --exclude) EXCLUDE="${EXCLUDE:+$EXCLUDE,}$2"; shift 2 ;;
    --include-archived) INCLUDE_ARCHIVED=1; shift ;;
    --list-only) LIST_ONLY=1; shift ;;
    --jobs) JOBS="$2"; shift 2 ;;
    --one) ONE="$2"; shift 2 ;;   # internal: scan a single repo (used by the parallel fan-out)
    *) echo "unknown flag: $1" >&2; exit 2 ;;
  esac
done

command -v gh >/dev/null || { echo "gh not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not authenticated: run gh auth login" >&2; exit 1; }

mkdir -p "$OUT/repos"
CUTOFF=$(date -u -d "-${MONTHS} months" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null \
  || date -u -v-"${MONTHS}"m +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || true)
[ -n "$CUTOFF" ] || { echo "cannot compute the activity cutoff with this date(1)" >&2; exit 1; }

# g — grep that does not fail the pipeline on "no match" (set -e + pipefail).
g() { grep "$@" || [ $? -eq 1 ]; }

# raw <repo> <path> — file content on the default branch, empty if missing.
raw() {
  gh api -H "Accept: application/vnd.github.raw" "repos/$ORG/$1/contents/$2" 2>/dev/null || true
}

scan_one() {
  local R="$1"
  echo "  $R" >&2
  BR=$(jq -r --arg r "$R" '.repos[] | select(.name == $r) | .default_branch' "$OUT/org.json")

  # gh prints the error body on stdout, so a failed call must not leak into TREE (empty repo,
  # rate limit, 5xx). The repo is then scanned as empty and flagged.
  TREE_ERR=false
  TREE=$(gh api "repos/$ORG/$R/git/trees/$BR?recursive=1" 2>/dev/null) || { TREE='{"tree":[],"truncated":false}'; TREE_ERR=true; }
  PATHS=$(printf '%s' "$TREE" | jq -r '.tree[] | select(.type == "blob") | .path')
  TRUNC=$(printf '%s' "$TREE" | jq '.truncated')

  # Paths worth knowing about — capped so a monorepo does not blow up the JSON.
  INTERESTING=$(printf '%s\n' "$PATHS" | g -E \
    '(^|/)(CLAUDE|AGENTS|README|CONTRIBUTING|ARCHITECTURE|CODEOWNERS|SECURITY)(\.md)?$|^\.claude/|^\.cursor/|^\.github/(workflows|actions)/|(^|/)Dockerfile[^/]*$|(^|/)docker-compose[^/]*\.ya?ml$|(^|/)Chart\.yaml$|(^|/)values[^/]*\.ya?ml$|(^|/)kustomization\.ya?ml$|\.tf$|(^|/)(go\.mod|go\.work|package\.json|pnpm-workspace\.yaml|turbo\.json|nx\.json|Cargo\.toml|pyproject\.toml|pom\.xml|build\.gradle(\.kts)?|Gemfile|mix\.exs)$|(^|/)(\.?release-please-config[^/]*\.json|\.?release-please-manifest[^/]*\.json|\.releaserc[^/]*|\.goreleaser\.ya?ml|renovate\.json|\.changeset/config\.json)$|^docs?/[^/]+\.md$|^docs?/(specs?|adr|adrs|decisions|runbooks?|playbooks?)/|^\.gitmodules$|(^|/)Makefile$|(^|/)Taskfile\.ya?ml$|(^|/)(serverless|app|fly|vercel|netlify|wrangler|skaffold|tilt)[^/]*\.(ya?ml|json|toml)$|(^|/)Tiltfile$' \
    | g -v -E '(^|/)(node_modules|vendor|third_party|\.terraform)/' \
    | awk -F/ '{print NF "\t" $0}' | sort -n -s -k1,1 | cut -f2- | head -400 || true)  # shallow first

  # Agent docs (head only) and skills (frontmatter only).
  AGENT_DOC=""
  for f in CLAUDE.md AGENTS.md; do
    if grep -Fqx -- "$f" <<<"$PATHS"; then AGENT_DOC="$f"; break; fi
  done
  AGENT_HEAD=""
  if [ -n "$AGENT_DOC" ]; then AGENT_HEAD=$(raw "$R" "$AGENT_DOC" | head -120); fi

  # Skills: any */skills/<name>/SKILL.md (repo skills under .claude/, plugin-shipped skills
  # under plugins/ or a plugin root), plus symlinked skill dirs, which are not blobs.
  SKILLS='[]'
  for s in $(printf '%s\n' "$PATHS" | g -E '(^|/)skills/[^/]+/SKILL\.md$' | g -v -E '(^|/)(node_modules|vendor)/' | head -80 || true); do
    FM=$(raw "$R" "$s" | awk 'NR==1 && /^---/ {f=1; next} f && /^---/ {exit} f {print}')
    NAME=$(printf '%s\n' "$FM" | sed -n 's/^name:[[:space:]]*//p' | head -1)
    [ -n "$NAME" ] || NAME=$(basename "$(dirname "$s")")   # no frontmatter: the folder name is the skill name
    DESC=$(printf '%s\n' "$FM" | sed -n 's/^description:[[:space:]]*//p' | head -1 | cut -c1-400)
    KIND=repo; case "$s" in .claude/skills/*) KIND=repo ;; *) KIND=plugin-or-nested ;; esac
    SKILLS=$(jq -c --arg p "$s" --arg n "$NAME" --arg d "$DESC" --arg k "$KIND" '. + [{path: $p, name: $n, description: $d, kind: $k}]' <<<"$SKILLS")
  done
  for l in $(printf '%s' "$TREE" | jq -r '.tree[] | select(.mode == "120000") | .path' | g -E '^\.claude/skills/[^/]+$' || true); do
    TGT=$(gh api "repos/$ORG/$R/contents/$l" --jq '.target // empty' 2>/dev/null || true)
    SKILLS=$(jq -c --arg p "$l" --arg t "$TGT" '. + [{path: $p, name: ($p | split("/") | last), description: "", kind: "symlink", target: $t}]' <<<"$SKILLS")
  done
  COMMANDS=$(printf '%s\n' "$PATHS" | g -E '^\.claude/(commands|agents)/' | jq -R . | jq -sc 'map(select(. != ""))')

  # Workflows: names + the lines that reveal deploys, environments, registries, reuse.
  WF='[]'
  for w in $(printf '%s\n' "$PATHS" | g -E '^\.github/workflows/[^/]+\.ya?ml$' | head -40 || true); do
    BODY=$(raw "$R" "$w")
    WNAME=$(printf '%s\n' "$BODY" | sed -n 's/^name:[[:space:]]*//p' | head -1)
    HITS=$(printf '%s\n' "$BODY" | g -E -i \
      '^[[:space:]]*environment:|uses:[[:space:]]*'"$ORG"'/|docker/build-push|docker push|ghcr\.io|\.pkg\.dev|\.dkr\.ecr\.|azurecr\.io|gcr\.io|docker\.io|(^|[[:space:]])REGISTRY[A-Z_]*:|helm (upgrade|install|push)|terraform (apply|plan)|kubectl (apply|rollout|set)|argocd|flux|vercel|netlify|fly(ctl)? deploy|wrangler|pages deploy|serverless deploy|gcloud (run|app|functions) deploy|aws (ecs|lambda|s3)|az (webapp|containerapp)|release-please|semantic-release|goreleaser|changesets|npm publish|pypi|cargo publish|^[[:space:]]*(push|pull_request|pull_request_target|release|workflow_dispatch|workflow_call|schedule):|cron:' \
      | g -v -E '^[[:space:]]*#' | sed 's/^[[:space:]]*//' \
      | awk '!seen[$0]++' | awk '/^environment:/ {print; next} {rest[++n]=$0} END {for (i=1;i<=n;i++) print rest[i]}' \
      | head -60)   # environment lines first, then file order; no alphabetical truncation
    WF=$(jq -c --arg p "$w" --arg n "$WNAME" --arg h "$HITS" '. + [{path: $p, name: $n, signals: ($h | split("\n") | map(select(. != "")))}]' <<<"$WF")
  done

  # Cross-repo references: mentions of <org>/<repo> in the files most likely to carry them.
  REFS_SRC=""
  for f in README.md "$AGENT_DOC" go.mod go.work package.json .gitmodules docker-compose.yml docker-compose.yaml; do
    if [ -n "$f" ] && grep -Fqx -- "$f" <<<"$PATHS"; then REFS_SRC+=$(raw "$R" "$f")$'\n'; fi
  done
  for tf in $(printf '%s\n' "$PATHS" | g -E '\.tf$' | head -30 || true); do
    REFS_SRC+=$(raw "$R" "$tf" | g -E 'source[[:space:]]*=' || true)$'\n'
  done
  REFS_SRC+=$(jq -r '.[].signals[]' <<<"$WF")$'\n'
  REFS=$(printf '%s' "$REFS_SRC" | g -o -i -E "$ORG/[A-Za-z0-9._-]+" \
    | sed -E "s#^[^/]+/##; s#\.git\$##" | sort -u | g -v -x "$R" | jq -R . | jq -sc 'map(select(. != ""))' || echo '[]')

  # Coarse signals from the path list.
  # Here-strings, not `printf | grep -q`: grep -q exits on the first match, printf takes
  # SIGPIPE, and pipefail reports a FOUND match as a failure on large trees.
  has() { if grep -qE -- "$1" <<<"$PATHS"; then echo true; else echo false; fi; }
  SIG=$(jq -nc \
    --argjson docker "$(has '(^|/)Dockerfile')" \
    --argjson helm "$(has '(^|/)Chart\.yaml$')" \
    --argjson kustomize "$(has '(^|/)kustomization\.ya?ml$')" \
    --argjson terraform "$(has '\.tf$')" \
    --argjson release_please "$(has 'release-please-config[^/]*\.json$')" \
    --argjson semantic_release "$(has '\.releaserc')" \
    --argjson goreleaser "$(has '\.goreleaser\.ya?ml$')" \
    --argjson changesets "$(has '\.changeset/config\.json$')" \
    --argjson monorepo "$(has '(^|/)(go\.work|pnpm-workspace\.yaml|turbo\.json|nx\.json)$')" \
    --argjson specs "$(has '^docs?/(specs?|adr|adrs|decisions)/')" \
    --argjson runbooks "$(has '^docs?/(runbooks?|playbooks?)/')" \
    --argjson codeowners "$(has '(^|/)CODEOWNERS$')" \
    '$ARGS.named')

  jq -n \
    --arg name "$R" --arg branch "$BR" --argjson truncated "$TRUNC" --argjson tree_error "$TREE_ERR" \
    --argjson file_count "$(printf '%s\n' "$PATHS" | g -c . || true)" \
    --arg interesting "$INTERESTING" --arg agent_doc "$AGENT_DOC" --arg agent_head "$AGENT_HEAD" \
    --argjson skills "$SKILLS" --argjson commands "$COMMANDS" --argjson workflows "$WF" \
    --argjson refs "$REFS" --argjson signals "$SIG" \
    '{name: $name, default_branch: $branch, tree_truncated: $truncated, tree_error: $tree_error, file_count: $file_count,
      signals: $signals, agent_doc: (if $agent_doc == "" then null else $agent_doc end),
      agent_doc_head: $agent_head, skills: $skills, claude_commands_agents: $commands,
      workflows: $workflows, refs_to: $refs,
      interesting_paths: ($interesting | split("\n") | map(select(. != "")))}' \
    > "$OUT/repos/$R.json"

}

if [ -n "$ONE" ]; then scan_one "$ONE"; exit 0; fi

echo "scanning org $ORG (active = pushed since $CUTOFF)" >&2

ORG_META=$(gh api "orgs/$ORG" 2>/dev/null | jq '{login, name, description, blog, public_repos, total_private_repos}' || echo '{}')

gh repo list "$ORG" --limit 1000 \
  --json name,description,primaryLanguage,isArchived,isFork,isPrivate,isTemplate,pushedAt,defaultBranchRef,repositoryTopics,url \
  2>/dev/null > "$OUT/.repolist.json" \
  || gh repo list "$ORG" --limit 1000 \
       --json name,description,primaryLanguage,isArchived,isFork,isPrivate,isTemplate,pushedAt,defaultBranchRef,repositoryTopics,url \
       > "$OUT/.repolist.json"

jq --arg cutoff "$CUTOFF" --arg only "$ONLY" --arg include "$INCLUDE" --arg exclude "$EXCLUDE" --argjson arch "$INCLUDE_ARCHIVED" --argjson meta "$ORG_META" '
  # Globs: * and ? only; everything else is literal.
  def glob: "^" + (gsub("(?<c>[.+^$(){}|\\[\\]\\\\])"; "\\\(.c)") | gsub("\\*"; ".*") | gsub("\\?"; ".")) + "$";
  def any_glob($pats): . as $n | any($pats[]; . as $p | $n | test($p | glob));
  ($only | split(",") | map(select(. != ""))) as $pick
  | ($include | split(",") | map(select(. != ""))) as $inc
  | ($inc | map(select(test("[*?]") | not))) as $named
  | ($exclude | split(",") | map(select(. != ""))) as $skip
  | {org: $meta, cutoff: $cutoff, include: $inc, exclude: $skip,
     repos: map({
       name, description, url, private: .isPrivate, fork: .isFork, template: .isTemplate,
       archived: .isArchived, pushed_at: .pushedAt,
       language: (.primaryLanguage.name // null),
       default_branch: (.defaultBranchRef.name // "main"),
       topics: [(.repositoryTopics // [])[] | .name? // .topic.name? // empty],
       excluded: (.name | any_glob($skip)),
       active: (if (.name | any_glob($skip)) then false
                elif ($pick | length) > 0 then (.name as $n | $pick | index($n) != null)
                elif (.name as $n | $named | index($n) != null) then true
                elif (.name | any_glob($inc)) then
                  ((.isArchived | not) or $arch == 1) and (.isFork | not) and (.pushedAt >= $cutoff)
                else false end)
     }) | sort_by(.pushed_at) | reverse}
' "$OUT/.repolist.json" > "$OUT/org.json"
rm -f "$OUT/.repolist.json"

ACTIVE=$(jq -r '.repos[] | select(.active) | .name' "$OUT/org.json")
if [ "$LIST_ONLY" = 1 ]; then
  jq -r '"in scope (\([.repos[] | select(.active)] | length)):", ([.repos[] | select(.active) | .name] | join(" ")),
         "excluded (\([.repos[] | select(.excluded)] | length)):", ([.repos[] | select(.excluded) | .name] | join(" ")),
         "not active (\([.repos[] | select((.active or .excluded) | not)] | length) older than \(.cutoff), archived or forks)"' "$OUT/org.json"
  exit 0
fi
N=$(printf '%s\n' "$ACTIVE" | g -c . || true)
echo "$N active repos of $(jq '.repos | length' "$OUT/org.json")" >&2

# Fan out: one worker process per repo, $JOBS at a time.
if [ -n "$ACTIVE" ]; then
  # One failed worker must not stop the post-pass; missing scans are reported below.
  printf '%s\n' "$ACTIVE" | xargs -P "$JOBS" -I{} bash "$0" "$ORG" "$OUT" --one {} || echo "some repo scans failed; see 'missing scan' lines" >&2
fi

# Post-pass: keep only references that name a real repo in the org, then summarize.
jq '[.repos[].name]' "$OUT/org.json" > "$OUT/.names.json"
printf 'repo\tlanguage\tagent_doc\tskills(no symlinks)\tworkflows\tsignals\trefs_to\n' > "$OUT/summary.tsv"
for R in $ACTIVE; do
  F="$OUT/repos/$R.json"
  [ -f "$F" ] || { echo "  missing scan for $R" >&2; continue; }
  jq --slurpfile names "$OUT/.names.json" '.refs_to |= map(select(. as $r | $names[0] | index($r)))' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
  LANG_=$(jq -r --arg r "$R" '.repos[] | select(.name == $r) | .language // "-"' "$OUT/org.json")
  jq -r --arg lang "$LANG_" '[.name, $lang, (.agent_doc // "-"), (.skills | map(select(.kind != "symlink")) | length | tostring),
          (.workflows | length | tostring),
          (.signals | to_entries | map(select(.value) | .key) | join(",")),
          (.refs_to | join(","))] | @tsv' "$F" >> "$OUT/summary.tsv"
done
rm -f "$OUT/.names.json"

# Repos outside the scope window that in-scope repos still depend on (reusable workflows, modules,
# packages, mentions). Activity is a poor proxy for importance: the most depended-on repos are
# often stable and rarely pushed. Excluded repos are never listed here.
jq -rs --slurpfile org "$OUT/org.json" '
  ($org[0].repos | map(select((.active or .excluded) | not)) | map({key: .name, value: .}) | from_entries) as $out
  | [ .[] | .name as $from | .refs_to[] | select($out[.]) | {to: ., from: $from} ]
  | group_by(.to) | map({repo: .[0].to, referenced_by: (map(.from) | unique)})
  | sort_by(-(.referenced_by | length))
  | .[] | [.repo, (.referenced_by | length | tostring), ($out[.repo].pushed_at // "-"), (if $out[.repo].archived then "archived" else "" end), (.referenced_by | join(","))] | @tsv
' $(for n in $ACTIVE; do f="$OUT/repos/$n.json"; [ -f "$f" ] && printf '%s ' "$f"; done) < /dev/null > "$OUT/out-of-window-deps.tsv" 2>/dev/null || : > "$OUT/out-of-window-deps.tsv"
if [ -s "$OUT/out-of-window-deps.tsv" ]; then
  echo "out-of-scope repos that in-scope repos depend on (consider adding them to include):" >&2
  awk -F'\t' '{printf "  %-40s used by %s repos (last push %s) %s\n", $1, $2, $3, $4}' "$OUT/out-of-window-deps.tsv" | head -15 >&2
fi

echo "done: $OUT/org.json, $OUT/repos/*.json, $OUT/summary.tsv" >&2
