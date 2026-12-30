# Playbook — {{TASK}}

**Repo:** `{{ORG}}/{{REPO}}` · **Entry doc:** `{{REPO}}/{{ENTRY_DOC}}` · **Docs:** `{{REPO}}/{{DOCS}}` (authoritative; read first)

## Steps

1. Read the repo's entry doc and the doc for this area: `{{REPO}}/{{DOCS}}`.
2. Branch from `origin/{{DEFAULT_BRANCH}}`, not local `{{DEFAULT_BRANCH}}`.
3. {{CROSS_REPO_STEP}}            <!-- only steps that span repos; link the rest -->
4. Build and test the way `{{REPO}}/{{BUILD_DOC}}` says.
5. {{RELEASE_OR_DEPLOY_STEP}}     <!-- e.g. "release-please cuts the version; see standards/ci-and-release.md" -->
6. If this changed how repos relate, update the [catalog](../catalog/repos.yaml) or [map](../map.md).

## Gotchas

- {{GOTCHA}} (learned in: {{SOURCE}})
