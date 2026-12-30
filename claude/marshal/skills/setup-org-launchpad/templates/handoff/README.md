# handoff/

Where sessions leave knowledge for the launchpad before it is merged into the catalog and standards.

1. A session that learned something the launchpad should know (a new environment, a moved doc, a
   decision, a gotcha) writes `from-<topic>-session.md` here. One file per session.
2. A later session (or `/refresh-launchpad`) merges the confirmed facts into
   [`../catalog/`](../catalog/), [`../map.md`](../map.md) or [`../standards/`](../standards/),
   and drops `unverified:` marks it can now confirm.
3. Once merged, delete the file (git history keeps it) or keep it as a provenance record.

Rules:
- **No secret values.** Name where a credential lives; never paste it.
- Mark anything uncertain with `# unsure`.
- Include too much rather than too little. Trimming is easier than chasing missing facts.
- These files are **inputs, not authority**. The catalog and standards stay the source of truth.
