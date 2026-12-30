# What a launchpad repo is, and the rules that keep it true

These are drawn from a launchpad that has been used daily across a multi-repo org (product monorepo,
package catalog, Terraform landing zone, customer installer, test infrastructure, internal
tools). These rules are what kept it useful. Without them it would have rotted.

## 1. Who reads it

An **agent starting a session** first, a human second. So:

- The root agent doc (`AGENTS.md`, with `CLAUDE.md` symlinked to it) is a **router**, not an
  essay. It is a table of *I want to… → playbook → repo*, then links to the catalog and
  standards. An agent should be able to route in one read.
- The catalog is **YAML**, so an agent can resolve repo → clone URL → entry doc → docs without
  parsing prose.
- Playbooks are **step lists** an agent executes, not background reading.

## 2. Own vs. index: the litmus test

> *If code in repo X changes, does this content need updating?*
> **Yes** → it belongs next to that code, in repo X. The launchpad links to it.
> **No, it is about how repos relate** → it belongs in the launchpad.

The launchpad **owns**: the repo catalog, the system map, the environment grid, the artifact routing
rules (which registry gets what), cross-repo standards, cross-repo playbooks, the index of
skills, and the launchpad skills.

The launchpad **points to**: every component spec, package doc, Terraform README, runbook and
build/test command. These live in their repos.

Why: the doc next to the code always wins. A copy in the launchpad becomes a second source of truth
within weeks, and it is wrong in a way nobody sees. A dead link at least shows that it is
broken.

## 3. Launchpad skills vs. repo skills

Claude Code only loads the skills of the **project it is rooted in**. A session that starts in
the launchpad sees the launchpad's skills. Once it `cd`s or opens a worktree in another repo, it sees that
repo's skills instead. That decides where a skill goes:

- **Launchpad skill**: invoked *before* you know which repo you are in, or one that spans repos:
  routing (`route-task`), the pre-merge sweep that reconciles the launchpad (`wrap-up`), refreshing
  the catalog (`refresh-launchpad`), and any workflow that touches several repos at once (release
  status across services, a cross-repo review).
- **Repo skill**: invoked after you have landed, in that repo's toolchain. It stays in the
  repo. The launchpad's `skills/README.md` only **indexes** it: repo, skill, one line.

A skill copied into the launchpad from a repo is stale on arrival, and it is not even in scope at the
moment you would want it.

## 4. Remembered vs. confirmed

Anything in the catalog that was inferred rather than read from an authoritative doc is listed
in that entry's `unverified:` field (in markdown: the statement ends with `(verify)`). Any
session that relies on it confirms it first, then removes it from the list. This keeps a guess
from turning into an apparent fact just because it was written down. It is a field, not a YAML
comment, because comments disappear for any agent that parses the file.

Standards carry a `_Last reviewed: YYYY-MM-DD_` line. A reviewer can then see how old a rule is.

## 5. The maintenance loop

A launchpad is only useful while it is true. Three mechanisms keep it true:

1. **`wrap-up` ends with "reconcile the launchpad".** After any task, ask: did this make the
   catalog, map or a standard wrong? If yes, fix it in a small PR to the launchpad. This is the step
   no repo's own wrap-up does.
2. **`handoff/`**: a session that learned something the launchpad should know (a new environment,
   a moved doc, a decision) drops one file `from-<topic>-session.md`. A later session reconciles
   it into the catalog and standards, then deletes it or keeps it as provenance. Handoff files
   are inputs, never authority. They hold no secrets: they name where a credential lives,
   never its value.
3. **`refresh-launchpad`**: re-scans the org and diffs it against the catalog: new repos, archived
   repos, new skills, new workflows, moved agent docs. It proposes the changes as one PR.

## 6. What a playbook looks like

```markdown
# Playbook — <task>

**Repo:** `<org>/<repo>` · **Entry doc:** `<repo>/CLAUDE.md` · **Specs:** `<repo>/docs/…` (authoritative — read first)

## Steps
1. <cross-repo step: e.g. "if the change adds a field to the shared types, change <lib> first">
2. Follow `<repo>/CONTRIBUTING.md` for build and test.          ← a link, not a copy
3. <cross-repo step: e.g. "images publish to <registry> — see standards/artifacts.md">
4. <what else to update in another repo, or in the launchpad>

## Gotchas
- <only things that bite across repos, each with where it was learned>
```

If a playbook would just restate one repo's CONTRIBUTING, do not write it. Make the router row
point straight at that doc instead.

## 7. What to leave out of a generated launchpad

- Release trains, deploy pipelines and on-call rotations that the org has not written down. The
  launchpad records what is true. It does not design process.
- Org-specific automation layers (autonomous ship loops, multi-agent orchestration). They are
  worth adding later, once the basic router is trusted.
- Anything personal: people's names in ownership fields only if the org already publishes them
  (CODEOWNERS), never from commit history.
