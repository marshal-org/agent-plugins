---
name: refresh-launchpad
description: Re-scan the {{ORG}} GitHub org and bring {{LAUNCHPAD}} up to date — new, archived or renamed repos, new or removed skills, moved agent docs, new workflows and edges, and pending handoff notes — proposed as one PR. Use monthly, after adding or archiving a repo, or when someone says "refresh the launchpad" or "is the catalog current?".
---

# Refresh {{LAUNCHPAD}}

The catalog is only useful while it is true. This skill compares the org as it is now with
what {{LAUNCHPAD}} says, and proposes the difference. Read-only on every repo except {{LAUNCHPAD}}.

1. **Scan** (read-only, `gh api` GETs only). `--scope catalog/scope.yaml` applies the
   launchpad's include and exclude globs and activity window. (If `catalog/repos.yaml` still has
   a 0.7.14 `exclude_from_scans:` list, move those names into `exclude:` first.) Excluded repos stay unread. Never
   drop the flag. To change what the launchpad covers, edit `catalog/scope.yaml` in a PR.
   ```bash
   bash .claude/skills/refresh-launchpad/scan-org.sh {{ORG}} <scratch>/scan --scope catalog/scope.yaml
   column -t -s$'\t' <scratch>/scan/summary.tsv
   ```
2. **Diff against the launchpad:**
   - Repos active in the scan but missing from the index `catalog/repos.yaml` and not in
     `out_of_scope` → propose an index line and a `catalog/repos/<name>.yaml` (read the repo's
     agent doc and README for `purpose`).
   - Repos in `out-of-window-deps.tsv` that 2+ covered repos depend on → propose adding them to
     `include` in `catalog/scope.yaml`.
   - Indexed repos now archived, deleted or renamed → propose moving them to `out_of_scope` or
     fixing the slug.
   - `entry_doc` or `docs` paths that no longer exist → fix the link.
   - Skills added or removed in any repo → update the table in `skills/README.md`.
   - New `refs_to` edges, or new reusable-workflow `uses:` → propose map and catalog edges,
     with the field listed under `unverified:`.
   - New workflow `environment:` names or registry hosts → propose `environments.yaml` /
     `artifacts.yaml` entries, listed under `unverified:`.
   - Entries whose `unverified:` fields you can now confirm from a doc → drop them from the list.
   - Files in `handoff/` → merge confirmed facts, then propose deleting the file.
   - Standards whose `_Last reviewed_` is more than 6 months old → list them for review. Do not
     edit them.
3. **Propose.** Show the diff as a short table (change → evidence). After approval, branch,
   edit, and run the check before opening **one** PR to {{LAUNCHPAD}}:
   ```bash
   bash .claude/skills/refresh-launchpad/check-launchpad.sh . --scan <scratch>/scan --remote {{ORG}}
   ```

Never copy a repo's doc into the launchpad while refreshing. Link it.
