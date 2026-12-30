---
name: wrap-up
description: Pre-merge sweep for any {{ORG}} task, in any repo — verify, docs, review threads, test plan, then reconcile {{LAUNCHPAD}} (catalog, map, standards) and leave a handoff note if needed. Defers repo-specific checks to the repo's own docs or wrap-up. Use before asking for a merge.
---

# Wrap up — before merge

Repo-generic. If the repo has its own wrap-up or pre-merge checklist, run that first. This
sweep adds the cross-repo steps.

1. **Verify.** Run the repo's own test and lint commands (from its docs, not from memory).
   Report what you ran and what it printed.
2. **Docs.** If behavior, config or a command changed, update the doc next to the code in the
   same PR.
3. **Version / changelog.** Follow the repo's release tooling. Do not hand-edit generated
   changelogs.
4. **Review threads.** Every review thread on the PR gets a reply (fixed, or why not) before
   it is resolved.
5. **Test plan.** Every item in the PR's test plan is checked, or marked as not done with a
   reason.
6. **Follow-ups.** Anything left out of scope becomes an issue in the owning repo, linked from
   the PR.
7. **Reconcile {{LAUNCHPAD}}** (the step no repo does). Ask: *did this task make {{LAUNCHPAD}} wrong or
   stale?*
   - A new repo, component, environment, registry or edge → update [`catalog/`](../../../catalog/) or [`map.md`](../../../map.md).
   - A doc moved → fix the link.
   - An `unverified:` field or `(verify)` statement you can now confirm → drop the mark.
   - A new cross-repo rule → add it to [`standards/`](../../../standards/).
   - A new repo skill → add a row to [`skills/README.md`](../../../skills/README.md).
   Fix it in a small, separate PR to {{LAUNCHPAD}}. Link, don't copy. If the work leaves state the
   next session needs, write a note in [`handoff/`](../../../handoff/README.md).

Report each step as done, not needed, or blocked (with the reason).
