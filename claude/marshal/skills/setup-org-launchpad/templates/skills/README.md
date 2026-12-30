# Skills — the org index

The launchpad is where a task starts, so it is also where you find out **what skills exist across
the org and where they live.** This file indexes them. It does not copy repo skills here.

## Why placement matters

Claude Code only loads the skills of the **project the session is rooted in**. While you are in
{{LAUNCHPAD}} you can run its skills. Once you `cd` into (or open a worktree on) another repo, that
repo's skills are the ones available. So:

- **Launchpad skills** are run *before* you know which repo you're in, or they span repos. They live
  in [`../.claude/skills/`](../.claude/skills/).
- **Repo skills** are run after you've landed in a repo. They stay in that repo's
  `.claude/skills/` and are only listed below.

## Launchpad skills (run from {{LAUNCHPAD}})

- **[`route-task`](../.claude/skills/route-task/SKILL.md)**: understand the task, route it to
  the owning repo, land there on a branch, hand off to that repo's docs.
- **[`wrap-up`](../.claude/skills/wrap-up/SKILL.md)**: pre-merge sweep in any repo, ending with
  "does {{LAUNCHPAD}} need an update?" and an optional handoff note.
- **[`refresh-launchpad`](../.claude/skills/refresh-launchpad/SKILL.md)**: re-scan the org and propose
  catalog and index updates as one PR.
{{PROMOTED_SKILLS}}

## Repo skills (run after route-task lands you in the repo)

| Repo | Skill | What it's for |
|---|---|---|
{{REPO_SKILL_ROWS}}

> Adding a skill? If you'd run it **before** knowing which repo you're in, it's a launchpad skill:
> put it in `../.claude/skills/` and list it above. Otherwise it belongs in the repo it serves.
> Just add a row here.
