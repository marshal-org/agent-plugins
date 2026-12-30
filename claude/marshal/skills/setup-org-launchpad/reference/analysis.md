# Turning the scan into a launchpad

## Reader brief

Give each reader subagent this brief, with its repo list and the scan dir filled in. Run all
readers in one message, so they run in parallel.

> You are reading repos in the GitHub org `<org>` to help build a launchpad repo, a "start here" map
> for agents. You only read. Never write to GitHub, never open issues or PRs, never print
> secret values.
>
> **Secrets.** Read files through `gh api` only. Never clone, not even shallow: some repos keep cleartext
> secrets (per-customer values, `.env`, tfvars). Never open `.env*`, `*.tfvars`, `secrets*`,
> `*credentials*`, or values files under a per-customer folder. If a doc says where a secret
> lives, record the location, never the value.
>
> **Budget.** About 15 file reads per repo. For a monorepo, read the root docs, the docs index
> and the component list. Do not read each component's source.
>
> Repos: `<repo-1>, <repo-2>, …`. A pre-scan for each is at `<scan-dir>/repos/<repo>.json`.
> Read it first: it lists the notable paths, the agent doc head, skills, workflows and
> references.
>
> For each repo, read through `gh api -H "Accept: application/vnd.github.raw"
> repos/<org>/<repo>/contents/<path>` (never clone) the agent doc, README, CONTRIBUTING, the docs index and the release and deploy workflows. Do not read
> source code beyond what is needed to name components.
>
> Write your result to `<work-dir>/readers/<batch>.json`: **only** a JSON array, one object per
> repo, no prose and no code fence. Then reply with just that path and the number of repos. This
> output rule overrides any reply convention in the repos you read (for example, a rule to end
> every reply with a status line). The objects:
> ```json
> {
>   "name": "repo",
>   "purpose": "one plain sentence: what it is and who uses it",
>   "class": "product|service|library|infra|deploy|mirror|content-catalog|agent-tooling|vendored|tooling|docs-site|marketing-site|org-profile|sandbox|launchpad|other",
>   "entry_doc": "CLAUDE.md|AGENTS.md|README.md|null",
>   "authoritative_docs": ["docs/specs/", "docs/runbooks/release.md"],
>   "components": {"apps/api": "one line"},
>   "how_to": {"build": "path to the doc or Make target that says how (not the commands)",
>              "test": "…", "release": "…", "deploy": "…"},
>   "ci": "GitHub Actions: what runs on PR, what runs on main/tag (one line)",
>   "release_tooling": "release-please|semantic-release|goreleaser|changesets|custom-workflow|manual|none",
>   "publishes": [{"what": "container image api", "where": "ghcr.io/org/api", "evidence": "path"}],
>   "deploys_to": [{"env": "staging", "target": "k8s cluster / vercel project / …", "evidence": "path"}],
>   "depends_on": [{"repo": "other-repo", "what": "THIS repo consumes it: Go module / reusable workflow / TF module / image", "evidence": "repo:path (may be in either repo)"}],
>   "consumed_by": [{"repo": "other-repo", "what": "THIS repo's output that the other repo uses, only if a file here says so", "evidence": "repo:path"}],
>   "cross_repo_rules": [{"rule": "short rule text", "evidence": "path#section"}],
>   "task_types": [{"task": "add a new X", "evidence": "path#section"}],
>   "skills": [{"name": "…", "toolchain_specific": true, "why": "one line"}],
>   "warnings": ["do-not-touch resources, customer projects, legacy things the docs warn about"],
>   "unsure": ["anything you guessed"]
> }
> ```
> Rules: every value comes from a file you read, with its path in `evidence`. If you did not
> find it, use null or [] and do not guess. Paths are relative to the repo root. Do not decide
> whether a skill belongs in the launchpad. Say only whether it depends on this repo's toolchain. The
> synthesis applies the 2+ repos rule.

## Classification hints

| Signal | Likely class |
|---|---|
| `go.work` / `pnpm-workspace.yaml` / `turbo.json` / `nx.json` + several `apps/*` | product monorepo (often the center) |
| Mostly `.tf`, `live/`, `envs/`, `modules/` | infra |
| Helm values, kustomize overlays, ArgoCD/Flux apps, one folder per customer/env | deploy |
| Library manifest, no Dockerfile, published to a package registry | library |
| Next.js/Astro/Docusaurus + a hosting config | docs-site / marketing |
| Generated from another repo by a publish workflow ("do not edit, generated from …") | mirror. Edges go from its source repo. Playbooks point at the source, never at the mirror. |
| Package/plugin/template definitions consumed by a product, with a lane or channel per branch | content-catalog |
| `profile/README.md` only (`.github` repo) | org-profile. Usually leave it out. |
| Shared skills, synced `CLAUDE.md` conventions, plugin sources; little code | agent-tooling. Link it from the router and the skills index. |
| A third-party project's source, kept as a fork or vendored copy | vendored. Index it only if in-scope repos build from it. |
| Anything else (one document, a data dump) | other. Say what it is in `purpose`. |
| Few commits, a name with `poc`, `sandbox`, `test`, `playground` | sandbox. Propose leaving it out. |

## Edges

Sources, strongest first:
1. A doc that says so ("images built here are deployed by `deploy`").
2. A reusable workflow `uses: <org>/<repo>/.github/workflows/…`.
3. A module or package dependency (`go.mod` require, `package.json` dependency, TF module
   `source = "git::…/<org>/<repo>"`, `.gitmodules`).
4. An artifact handoff: repo A publishes `ghcr.io/<org>/x` and repo B's values or manifests
   pull `ghcr.io/<org>/x`.
5. A bare mention in a README. Weakest: list it under `unverified:`.

Write edges as `from → to: what flows`. In `map.md`, draw them as a mermaid `graph TD`, with
the launchpad drawn as a dotted "routes to" node, as in the template.

## Environments

Fill `environments.yaml` only from evidence:
- workflow `environment:` names and the jobs that use them;
- IaC folder names (`live/prod`, `envs/staging`) and state backends;
- values files (`values-prod.yaml`) and the hostnames in them;
- hosting configs (vercel/netlify/fly) and their project names.

Record *what serves what*: env → where it runs → which repos deploy to it → how (workflow
path). Never invent hostnames or account IDs. Copy them from files, or leave `TODO:`.

Not every org runs clusters. The template's `kind` field covers the common shapes:
`cluster`, `vm`, `serverless`, `static-hosting` (Pages, Cloudflare, Vercel, Netlify),
`package-registry`, and `channel` (release lanes or branches that consumers follow, such as a
catalog's `dev → staging → main`). Use the closest one. Do not invent a new schema.

## Standards worth extracting

A rule found only in an out-of-scope repo (a sandbox, an excluded repo) goes in the launchpad
only if it is about an in-scope repo. Otherwise leave it out, and mention it in that repo's
`out_of_scope` reason so the next refresh knows it was seen.

A rule belongs in `standards/` when it is cross-repo:
- **artifact routing**: which registry or feed gets which artifact, and what never goes where;
- **infra discipline**: "all cloud resources in Terraform in `<repo>`", how to reconcile drift;
- **security invariants** that span services;
- **CI and release**: how versions are bumped, what tagging triggers, which repos share
  workflows;
- **do-not-touch lists**: customer accounts, legacy projects;
- **language conventions** shared by several repos (only if the repos already state them).

Each standard says where its rule was found (repo + path) and has a `_Last reviewed_` line.

## Promoting skills

Compare skills across repos by name and description. Promote to a launchpad skill only when:
- the same workflow appears in 2+ repos (e.g. each repo has its own "open a PR" skill), **and**
- it does not depend on one repo's toolchain.

Before promoting, read both bodies (`gh api … contents/<path>/SKILL.md`). The scan only has
the frontmatter, and two skills with the same name can do different things.

Skills in a **mirror** repo are copies of skills in its source repo. Count and index them once,
under the source repo, and note that the mirror publishes them.

Otherwise index it in `skills/README.md` under its repo. When you promote one, propose (in the
plan) removing the duplicates from the repos later. Do not do it as part of building the launchpad.
