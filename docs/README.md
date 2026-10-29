# Documentation

Playbooks and shared-pattern workflow docs for the reference architecture.
Each is a workflow document — decision points, trade-offs, and one short
illustrative snippet where genuinely clarifying — not a manifest set to
apply as-is.

## Contents

Per-archetype playbooks (see [`../ARCHITECTURE.md`](../ARCHITECTURE.md) for
what each archetype is and how they relate):

- [`edge-ai-node-cluster.md`](edge-ai-node-cluster.md) — early-stage
  edge-AI experimentation archetype.
- [`edge-observability-cluster.md`](edge-observability-cluster.md) —
  lightweight support/observability archetype.
- [`edge-inference-cluster.md`](edge-inference-cluster.md) — mature
  multi-node inference archetype.

Shared-pattern workflows, applicable across archetypes:

- [`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md)
- [`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md)
- [`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md)
- [`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md)
- [`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md)
- [`privacy-preserving-training-workflow.md`](privacy-preserving-training-workflow.md)
- [`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md)
- [`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md)
- [`resource-constrained-operation-workflow.md`](resource-constrained-operation-workflow.md)
- [`archetype-promotion-workflow.md`](archetype-promotion-workflow.md)
- [`time-synchronization-workflow.md`](time-synchronization-workflow.md)
- [`actuation-and-fail-safe-workflow.md`](actuation-and-fail-safe-workflow.md)
- [`human-escalation-workflow.md`](human-escalation-workflow.md)
- [`device-enrollment-and-decommissioning-workflow.md`](device-enrollment-and-decommissioning-workflow.md)
- [`resilience-validation-workflow.md`](resilience-validation-workflow.md)
- [`schema-evolution-workflow.md`](schema-evolution-workflow.md)
- [`patch-and-vulnerability-management-workflow.md`](patch-and-vulnerability-management-workflow.md)

See [`../CRITERIA_MAPPING.md`](../CRITERIA_MAPPING.md) for how the
decisions in these docs map to the resilience/trustworthiness evaluation
criteria used in the accompanying articles.
