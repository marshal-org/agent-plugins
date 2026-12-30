# {{LAUNCHPAD}}

**The `{{ORG}}` context repo: the starting point for every session.**

Whatever you are about to change in `{{ORG}}`, start here. {{LAUNCHPAD}} tells you which repo owns
what, how the repos connect, where things run, which rules hold across all repos, and the
steps for common tasks.

It is written for an **AI agent starting a session** first, and for people second. Agents:
read [`AGENTS.md`](AGENTS.md), the router.

## What lives here (and what doesn't)

- **Owns:** the repo catalog, the system map, the environment grid, the artifact routing
  rules, cross-repo standards and playbooks, and the launchpad skills.
- **Points to:** every spec, runbook, build/test command and package doc. These stay in their
  own repos. {{LAUNCHPAD}} links to them and never holds a copy.

## Layout

```
AGENTS.md / CLAUDE.md   Agent entry: the router
README.md               This file: human entry
map.md                  How the repos and environments fit together
catalog/                Machine-readable: repos, environments, artifacts
standards/              Cross-repo rules
playbooks/              "I want to do X" → steps, one per task type
skills/README.md        Launchpad skills + index of every repo's skills
handoff/                Notes from sessions, waiting to be merged into the catalog
.claude/skills/         route-task, wrap-up, refresh-launchpad
```

## The org at a glance

| Repo | Purpose |
|---|---|
{{REPO_ROWS}}

See [`map.md`](map.md) for how they relate.

## Using it

1. Start a Claude Code session in this repo.
2. `/route-task <issue URL or one-line description>`: it picks the repo and lands you there on a branch.
3. Work in that repo, following its own docs.
4. `/wrap-up` before merging. It also checks whether {{LAUNCHPAD}} needs an update.
5. `/refresh-launchpad` monthly, or after adding or archiving a repo.
