---
name: setup-org-launchpad
description: Build a launchpad repo for a GitHub organization, the "start here" repo that every agent session and new engineer opens first. Scans every active repo, works out what each one is for and how they connect, and generates a router for agents, a repo catalog, a map of the system, environments, playbooks, cross-repo standards, an index of each repo's skills, shared skills (route-task, wrap-up, refresh-launchpad) and a handoff folder. Recommends a new private repo, or taking over an existing start-here repo, and creates it after approval. Use when someone says "set up an org launchpad", "build a launchpad for my org", "create a start-here or context repo", "map our GitHub org for agents", "onboard Claude to all our repos", or "refresh the launchpad".
---

# Build a launchpad repo for an organization

A launchpad repo is where every agent session in an org starts. It answers four questions before any
code is touched: *which repo owns this task, how do the repos connect, what rules hold across
all of them, and what is the next step*. Then it sends the agent to the owning repo and that
repo's own docs.

This skill scans a GitHub org, proposes the launchpad, and builds it. The design is in
[`reference/principles.md`](reference/principles.md). Read it before Step 5. The one rule that
outranks everything else: **the launchpad indexes and points. It owns only content that spans repos.
It never copies a doc that lives next to its code.**

Two modes:
- **build** (default): no launchpad yet. Steps 1–8.
- **refresh**: a launchpad exists (one this skill built, or one like it). Run Steps 1–3, then diff
  the findings against its `catalog/` and `skills/README.md` and propose a PR with the changes.
  The generated launchpad carries its own `refresh-launchpad` skill for this, so later refreshes run from
  inside the launchpad.

Everything up to Step 7 is **read-only on GitHub**. Nothing is created, pushed or commented on
until the person approves the plan in Step 4 and the files in Step 7.

---

## Step 1 — Scope

Settle these before scanning. Ask only what the conversation has not already answered:

- **Which org.** One GitHub org per launchpad. The scripts scan and check one org. Repos in
  other orgs can appear in `map.md` as external edges, but not in `catalog/repos.yaml`. For
  several orgs, build one launchpad per org and link them from each other's router.
- **Access.** `gh auth status` must pass, with read access to the org's private repos. If
  `gh repo list <org>` returns only public repos while the org has private ones, say so: the
  launchpad would be built on a partial view.
- **Exclusions.** Repos the person wants left out entirely. Pass them as `--exclude a,b`
  to the scan, so they are never read. An excluded repo is not an existing launchpad, even if
  it looks like one. Record each one under `out_of_scope` with the reason "excluded by request",
  **and** under `exclude_from_scans:` in `catalog/repos.yaml`. `refresh-launchpad` passes that
  list back to the scan (`--exclude-from`), so later refreshes never read those repos either.
- **Activity window.** Default: repos pushed in the last 12 months, not archived, not forks.
  For a large org (more than ~60 active repos), ask whether to scope to a team, a topic or a
  named list. A launchpad for 200 repos is fine, but the first version should cover the repos people
  actually work in.

## Step 2 — Scan (deterministic)

```bash
SCAN=<scratch-dir>/launchpad-scan-<org>
bash <this-skill>/scripts/scan-org.sh <org> "$SCAN"     # --exclude a,b  --months N  --repos a,b  --jobs N
column -t -s$'\t' "$SCAN/summary.tsv"
```

It uses only `gh api` GETs. It writes `org.json` (every repo, with an `active` flag) and one
JSON per active repo: the agent doc (`CLAUDE.md`/`AGENTS.md`) head, skills with their
frontmatter, `.claude/commands|agents`, workflows with their deploy/release/registry lines,
coarse signals (docker, helm, terraform, release tooling, monorepo, specs), references to other
repos in the org, and up to 400 notable paths, shallow first. The `skills` column in
`summary.tsv` leaves out symlinked skill dirs (they point at a skill already counted). About 2 seconds per repo, 6 at a
time.

**Look for an existing launchpad.** These are signs that one exists: a repo named `atlas`, `launchpad`,
`handbook`, `engineering`, `docs`, `platform-docs` or `.github` that has mostly markdown, or a
repo whose `refs_to` names many other repos. If you find one, stop and ask whether to
**extend it** or build alongside it. **Default: extend it.** That means refresh mode, with one
PR into that repo. Two launchpads is the worst outcome. Build alongside only when the person says the
existing one is abandoned or is for a different audience.

## Step 3 — Read and analyse (subagents)

The scan gives facts. The catalog needs judgement: what each repo is *for*, which rules span
repos, what a person actually does in each repo. Fan out readers, about 5 repos per subagent,
at most 4 at once. A large monorepo (the `monorepo` signal, or more than ~2,000 files) gets a
reader to itself. Use the brief in
[`reference/analysis.md`](reference/analysis.md#reader-brief) verbatim. Each reader returns
the JSON shape given there. Readers only read, through `gh api`, one file at a time. They
never write to GitHub and **never clone**. Some repos keep secrets in cleartext, such as
per-customer values or `.env` files, and a clone copies them to disk.

Save each reader's reply to `<scratch>/readers/<batch>.json` before you use it. Readers often
wrap the JSON in a ```` ```json ```` fence even when told not to. Strip the fence and parse.
Do not send the reader back to try again.

Then synthesise, following [`reference/analysis.md`](reference/analysis.md):

1. **Classify** every active repo with the reader enum: product, service, library, infra,
   deploy, mirror, content-catalog, tooling, docs-site, marketing-site, org-profile, sandbox,
   launchpad. Mark the center of the system if there is one.
2. **Edges.** Turn `refs_to`, reusable-workflow `uses:`, module sources, image and package
   names into a list of `from → to: what flows`. Mark every edge you inferred but did not see in
   a doc as `unverified`.
3. **Environments and artifacts.** Read them from workflow `environment:` keys, deploy targets,
   registry hosts, IaC folder names and values files. Fill these only where you have evidence.
   An empty `environments.yaml` with a `TODO` is better than an invented one.
4. **Task types → playbooks.** Each playbook answers "I want to do X". Propose one only for a
   task you have evidence people do, such as a repo with a CONTRIBUTING guide, an "add a …"
   section in a README, or a release workflow. Usually 3–8.
5. **Standards.** Find rules that appear in two or more repos' agent docs, or that one repo
   states about another ("images go to X", "never touch project Y", "all infra in Terraform").
   Those are cross-repo and belong in the launchpad. Rules about one repo's own code stay in that
   repo.
6. **Skills.** List every repo's skills. A skill that appears in two or more repos with near
   the same body is a candidate to **promote** to a launchpad skill. Repo skills stay where they are
   and are only indexed.

## Step 4 — Propose the plan (one decision brief)

Show what you found and ask every open question at once. If a `decision-brief` skill is
available, use it. If not, use `AskUserQuestion` for up to 4 questions, then a numbered list
with your recommendation marked on each. Always include:

| # | Question | Default recommendation |
|---|---|---|
| Q1 | **Where the launchpad lives** | See [`reference/placement.md`](reference/placement.md). A **new private repo**, or an existing start-here repo whose root it takes over. Never a folder inside another repo. |
| Q2 | **Name** | `launchpad`, or `atlas` (it means "the map"). Offer only free names: check each with `gh api repos/<org>/<name>` (404 = free). |
| Q3 | **Repos in scope** | The active list from Step 2, with sandboxes and dead experiments left out. List what was left out. |
| Q4 | **Playbooks** | The 3–8 from Step 3, each with its evidence. |
| Q5 | **Standards** | The cross-repo rules found, each with the repos it was found in. |
| Q6 | **Launchpad skills** | `route-task`, `wrap-up` and `refresh-launchpad` by default. Add any promoted duplicates. |
| Q7 | **Back-links** | Whether to open a one-line PR in each repo's agent doc that points to the launchpad ("Org context: `<org>/<launchpad>`"). Default: **no** for the first version. Offer it after the person has used the launchpad. |
| Q8 | **House rules** | Whether the router should carry a "Communication" section (how agents report back). Default: a short neutral one that they can edit. |

Also show, in a short table: repo → class → one-line purpose → edges. This is the map they
are approving.

## Step 5 — Generate the launchpad (locally)

Build into a local directory first: `~/repos/<launchpad>` if the person keeps repos there, otherwise
a scratch dir. Start from [`templates/`](templates/) and fill it in. Do not ship an empty
template. Every section is filled from the scan, or removed, or left as a clearly marked
`TODO:` that says what evidence is missing.

```
<launchpad>/
  AGENTS.md                 router: task → playbook → repo (CLAUDE.md is a symlink to it)
  CLAUDE.md -> AGENTS.md
  README.md                 human entry: what the launchpad is, layout, org at a glance
  map.md                    how the repos fit together (mermaid graph + one paragraph per edge)
  catalog/
    repos.yaml              every in-scope repo: slug, clone, purpose, class, language, CI,
                            entry doc, authoritative docs, components (monorepos), edges
    environments.yaml       only if evidence: envs/clusters/hosts, what serves what
    artifacts.yaml          only if evidence: registries/package feeds and what goes where
  playbooks/<task>.md       one per approved task type
  standards/<rule>.md       one per approved cross-repo rule, each with "Last reviewed"
  skills/README.md          launchpad skills + an index of every repo's skills (index, don't copy)
  handoff/README.md         where sessions leave knowledge for the launchpad to absorb
  .claude/skills/route-task/  orient → route → land on a branch in the owning repo
  .claude/skills/wrap-up/     pre-merge sweep that ends by reconciling the launchpad
  .claude/skills/refresh-launchpad/ re-scan the org and propose catalog updates (+ scan-org.sh)
```

Rules while writing:
- **Link, don't copy.** A playbook names the repo's own doc and the path to it
  (`<repo>/docs/release.md`). It never pastes the steps from that doc. The launchpad's own steps are
  only the cross-repo glue: which repo first, what to update in another repo, which standard
  applies.
- **Mark what was inferred so a parser can see it.** A fact read from a doc carries no mark.
  For a fact inferred from file names or workflow lines, the catalog entry lists that field
  under `unverified: [purpose, depends_on]`. In markdown, the statement ends with `(verify)`.
  A YAML `# verify` comment disappears for any agent that parses the file, so the launchpad does not
  use it.
- **Quote free text in YAML.** Write every `purpose`, `ci`, `warnings` and other prose value as
  a folded block (`>`) or a quoted string. An unquoted value that contains `: ` breaks the whole
  file.
- **No secrets.** Name where a credential lives (a secret store path, a CI secret name). Never
  write a value. Never copy `.env` contents.
- **Real slugs, clone URLs and default branches** from `org.json`. No placeholders left.
- Copy `scripts/scan-org.sh` and `scripts/check-launchpad.sh` into `.claude/skills/refresh-launchpad/` so
  the launchpad can refresh and check itself.
- Ship `playbooks/_TEMPLATE.md` and `standards/_TEMPLATE.md` as they are. They are the starting
  point for the next playbook or standard, and the checker skips them.
- Index `.claude/commands/` and `.claude/agents/` next to the skills in `skills/README.md`.
  Index plugin-shipped skills (scan `kind: plugin-or-nested`) under the repo they ship from.

Then check it:

```bash
bash <this-skill>/scripts/check-launchpad.sh <launchpad-dir> --scan "$SCAN" --remote <org>
```

It checks that the YAML parses, that every relative link resolves, that no `{{…}}` placeholders
are left, that the `CLAUDE.md` symlink exists, that every catalog repo exists in the org scan,
and that every backticked cross-repo path (`` `repo/docs/x.md` ``) exists on GitHub. It also
greps for secret-looking strings. Fix everything it reports before Step 6. If
`catalog/repos.yaml` does not parse, the checker stops the catalog checks. Fix that first.

## Step 6 — Walk the person through it

Show the tree, the router table, the map and one playbook in full. List every `unverified:` item, `(verify)` mark and
`TODO:` with what would confirm it. Ask for corrections. This is the cheapest moment to fix a
wrong purpose or a missing edge.

## Step 7 — Create it (after explicit approval)

Creating a repo and pushing to it is outward-facing. Confirm first, then:

- **New repo:**
  ```bash
  gh repo create <org>/<launchpad> --private --description "Start here: map of the <org> repos for agents and people"
  cd <launchpad-dir> && git init -b main && git add -A && git commit -m "feat: initial launchpad"
  git remote add origin https://github.com/<org>/<launchpad>.git && git push -u origin main
  ```
  Use `--private` unless the person says otherwise. A launchpad describes the internals of the
  system.
- **Taking over an existing start-here repo, or extending a launchpad:** branch from
  `origin/<default>`, add the files at the repo root, open a PR. Never push to the default
  branch.
- **Back-links (only if Q7 = yes):** one small PR per repo that adds a single line to its agent
  doc. List the PRs. Do not merge them.

If `gh repo create` fails (no org permission to create repos), stop and give the person the
exact command for an org admin. Do not create the repo under a personal account instead.

## Step 8 — Report

Lead with the link. Then: repos catalogued (and left out), playbooks, standards, launchpad skills,
open `unverified`/`TODO:` items, and how to use it: *start each session in the launchpad, run
`/route-task <issue or description>`, finish with `/wrap-up`, and run `/refresh-launchpad` monthly or
after adding a repo.*

---

## Guardrails

- Read-only until Step 7. No issues, comments, labels or PRs on any repo before approval.
- Never copy a spec, README section or runbook into the launchpad. Link to it. A stale copy is wrong
  and nobody can see that it is. A dead link is at least visibly dead.
- Never invent environments, owners or release flows. Leave a `TODO:` that names the missing
  evidence.
- Private data stays private: the launchpad is created private, and nothing from the scan is sent to
  any outside service.
- A repo the person called out of scope stays out, even if the scan finds edges to it. Note the
  edge as "external".
