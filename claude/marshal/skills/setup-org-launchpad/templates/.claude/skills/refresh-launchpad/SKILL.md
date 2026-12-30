---
name: refresh-launchpad
description: Re-scan the {{ORG}} GitHub org and bring {{LAUNCHPAD}} up to date — new, archived or renamed repos, new or removed skills, moved agent docs, new workflows and edges, and pending handoff notes — proposed as one PR. Use monthly, after adding or archiving a repo, or when someone says "refresh the launchpad" or "is the catalog current?".
---

# Refresh {{LAUNCHPAD}}

The catalog is only useful while it is true. This skill compares the org as it is now with
what {{LAUNCHPAD}} says, and proposes the difference. Read-only on every repo except {{LAUNCHPAD}}.

1. **Scan** (read-only, `gh api` GETs only). `--exclude-from` keeps every repo under
   `exclude_from_scans:` unread. Never drop it.
   ```bash
   bash .claude/skills/refresh-launchpad/scan-org.sh {{ORG}} <scratch>/scan --exclude-from catalog/repos.yaml
   column -t -s$'\t' <scratch>/scan/summary.tsv
   ```
2. **Diff against the launchpad:**
   - Repos active in the scan but missing from `catalog/repos.yaml` and not in
     `out_of_scope` → propose an entry (read the repo's agent doc and README for `purpose`).
   - Catalog repos now archived, deleted or renamed → propose moving them to `out_of_scope` or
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
