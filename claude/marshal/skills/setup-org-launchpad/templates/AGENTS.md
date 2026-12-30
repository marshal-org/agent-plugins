# {{LAUNCHPAD}} — start here

You are in **{{LAUNCHPAD}}**, the context repo for the `{{ORG}}` organization. Every session in
`{{ORG}}` starts here. Read this file, find your task in the router, open the playbook it
names, then go to the repo it names and follow that repo's own docs.

> **What {{LAUNCHPAD}} is:** a map and the glue between repos. It *indexes* where everything lives
> and *owns* only what spans repos: the [repo catalog](catalog/repos.yaml), the
> [map](map.md), the environments, the cross-repo standards and the playbooks. It never copies
> a doc that lives next to its code. Always follow the link to the doc in the repo that owns it.

> **Shortcut:** run [`/route-task`](.claude/skills/route-task/SKILL.md) with an issue link or a
> one-line description. It routes the task, lands you in the owning repo on a branch, and hands
> you to that repo's docs. Finish with [`/wrap-up`](.claude/skills/wrap-up/SKILL.md).

## Router — pick your task

| I want to… | Go to | Repo |
|---|---|---|
{{ROUTER_ROWS}}
| Change **{{LAUNCHPAD}} itself** (catalog, map, standards, playbooks) | you're here; see the rules below | `{{ORG}}/{{LAUNCHPAD}}` |

Not sure which repo owns what? → [`catalog/repos.yaml`](catalog/repos.yaml) and [`map.md`](map.md).

## The catalog (machine-readable)

- [`catalog/repos.yaml`](catalog/repos.yaml) — the index: one line per repo, plus `aliases` for product names. Detail per repo: `catalog/repos/<name>.yaml`.
{{CATALOG_LINES}}

## Standards (cross-repo, authoritative here)

{{STANDARD_LINES}}

## Skills

Launchpad skills (available while your session is rooted here) and an index of every repo's own
skills: [`skills/README.md`](skills/README.md).

## Rules for maintaining {{LAUNCHPAD}}

1. **Index, don't copy.** If content must change when code in another repo changes, it belongs
   next to that code. Link to it here. Only *relationships between repos* live here.
2. **Prefer links to copies.** A dead link is visibly dead; a stale copy is invisibly wrong.
3. A catalog field listed under `unverified:` (or a statement ending in `(verify)`) was
   inferred, not confirmed. Check it before you rely on it, then drop the mark.
4. Learned something the launchpad should know? Fix it in a small PR, or drop a note in
   [`handoff/`](handoff/README.md).

{{COMMUNICATION}}
