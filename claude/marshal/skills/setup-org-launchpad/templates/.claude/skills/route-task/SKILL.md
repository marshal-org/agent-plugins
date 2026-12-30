---
name: route-task
description: Start any task in the {{ORG}} org. Understand the task, route it to the repo that owns it (router + catalog), land in that repo on a fresh branch (clone or worktree), then follow that repo's own docs. Use at the very start of a task, given an issue or PR link or a one-line description.
---

# Route a task — from {{LAUNCHPAD}}

{{LAUNCHPAD}} is the map. A task starts here, at the router. This skill **routes and lands**. The
build, test and release steps live in the owning repo's docs, and this skill sends you there.

## Step 1 — Understand the task

Accept an issue or PR URL or number, or a plain description. For a GitHub link, read all of it:

```bash
gh issue view <n> -R {{ORG}}/<repo> --json number,title,body,labels,comments
gh pr view   <n> -R {{ORG}}/<repo> --json number,title,body,headRefName,comments,reviews
```

Know **what** is asked, **why**, and **how you'll know it's done** before going further. Skim
[`handoff/`](../../../handoff/): a previous session may have left context for this work.

## Step 2 — Route to the owning repo

Use the router in [`AGENTS.md`](../../../AGENTS.md), the [playbooks](../../../playbooks/) and
[`catalog/repos.yaml`](../../../catalog/repos.yaml) (`purpose`, `components`). If the task spans
repos, name the **primary** repo (where most code lands) and list the others.

Say the route in one line before moving on, e.g. *"Change to `apps/web` → `{{ORG}}/<repo>`,
playbook `<name>`."* If you can't pick the repo with confidence, ask. Landing in the wrong
repo wastes the most time.

## Step 3 — Land on a branch

Take `clone` from the catalog. Clone if needed, then **branch from the remote default branch,
never the local one** (the local one may carry someone's unpushed commits):

```bash
git fetch origin && git status          # look at the working tree first
git checkout -b <branch> origin/<default_branch>       # clean tree
# dirty tree or someone else's branch → isolate instead of switching:
git worktree add -b <branch> ../<repo>-wt/<branch> origin/<default_branch>
```

Branch name: `<issue-number>-<short-slug>`, lowercase, at most 60 characters. Use the PR's
branch as-is if one exists.

## Step 4 — Follow the repo's own docs

1. Read the playbook you routed to. It names the entry doc, the authoritative docs and the
   cross-repo gotchas.
2. Read the repo's entry doc (`CLAUDE.md` / `AGENTS.md` / README) and the relevant spec before
   writing code.
3. Never carry one repo's build, test or deploy commands into another. Get them from that
   repo's docs.
4. Check the [standards](../../../standards/) your change touches. They hold in every repo.

## Step 5 — Close the loop

Before merging, run [`/wrap-up`](../wrap-up/SKILL.md). It includes the step no repo does:
checking whether {{LAUNCHPAD}} is now wrong or stale.

## Guardrails

- Five different attempts at the same blocker failed? Stop and report what you tried.
- Confirm before force-pushing, `reset --hard`, or deleting branches, worktrees or data.
- Out-of-scope problem found? Open an issue in the owning repo. Don't fix it inline.
