# Where the launchpad should live

**A launchpad is always the root of its own repo.** Claude Code loads skills only from
`.claude/skills/` at the root of the project a session starts in, and the launchpad's own skills
link to `AGENTS.md`, `catalog/` and `handoff/` as the repo root. A launchpad in a folder inside
another repo (`docs/launchpad/`) would have skills that never load, or that point at the wrong
files.

| Option | When it fits | Watch out for |
|---|---|---|
| **A. New private repo** `<org>/launchpad` or `<org>/atlas` | **Default.** Any org with 2+ active repos. Also when one monorepo holds most of the work: the launchpad is small, and a separate repo keeps its PRs out of the product's CI and release tooling. | Needs repo-create permission in the org. Name must be free (`gh api repos/<org>/<name>` → 404). |
| **B. Take over an existing start-here repo** | The org already has a repo that agents and people read first, holding only docs about how to work (`handbook`, `engineering`), not product or customer docs. The launchpad becomes its root, and existing pages stay as they are and are linked from the router. | Ask before restructuring someone else's repo. Do not use a customer-docs or marketing repo. |
| **C. The org's `.github` repo** | Rarely. Only for a fully open-source org whose map is public anyway. | Its `profile/README.md` is public. Do not recommend it when any in-scope repo is private. |

Signals from the scan:

- **An existing launchpad-like repo** (SKILL.md Step 2): offer B or refresh mode.
- Otherwise **A**.

Naming: short, and not the name of a product or component. `launchpad` says what it is for.
`atlas` works because it means "the map". Avoid `docs`, since it gets confused with product docs.
