# The map — how {{ORG}} fits together

The narrative companion to [`catalog/repos.yaml`](catalog/repos.yaml). Read this for the shape
of the whole system. Use the catalog and playbooks for the specifics.

## In one line

{{ONE_LINE}}

## How the repos relate

```mermaid
graph TD
  H[{{LAUNCHPAD}}<br/>start here]
{{MERMAID_NODES}}

  H -.routes to.-> {{MERMAID_ROUTE_TARGETS}}
{{MERMAID_EDGES}}
```

{{EDGE_PARAGRAPHS}}

## Where things run

{{ENVIRONMENTS_PARAGRAPH}}
