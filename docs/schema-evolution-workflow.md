# Schema Evolution Workflow

## Purpose / scope

[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md)
defines an initial schema but never addresses changing it later — and by
this point in the repository, at least four other documents depend on
that schema's shape:
[`edge-ai-node-cluster.md`](edge-ai-node-cluster.md),
[`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md),
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md),
and
[`time-synchronization-workflow.md`](time-synchronization-workflow.md).
A schema change that isn't handled deliberately can break any of them.
This document covers the decisions in evolving a schema without an
uncontrolled break.

## Decision: additive vs. breaking changes

**Additive changes** — a new nullable column, a new column with a
default, a new table — are safe to roll out without coordinating every
consumer, since existing queries and code continue to work unchanged.

**Breaking changes** — removing or renaming a column, changing a column's
type or meaning, tightening a constraint an existing row might violate —
need a defined rollout sequence, not an in-place swap. The standard
pattern is **expand-contract**: add the new shape alongside the old,
migrate every consumer to the new shape, confirm nothing still reads or
writes the old shape, and only then remove it. Swapping in place instead
means every consumer must be updated in the same instant the schema
changes, which is rarely achievable across independently-deployed
consumers.

## Decision: coordination scope

Whether a breaking change needs the full expand-contract treatment depends
on how many independent consumers the schema actually has. If a given
table is used by only one workload with a single deployment, a
coordinated single-deploy change may be simpler and sufficient. If it's
used by multiple independently-deployed consumers — which, per the
dependents listed above, is the common case for the schema in
[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md) —
expand-contract is not optional convenience, it's what avoids an outage in
whichever consumer wasn't updated in the same instant as the others.

## Decision: how migrations are executed

A schema migration is a one-time, often-irreversible action, not an
idempotent "desired state" the same way a workload's declared
configuration is — the same distinction
[`edge-inference-cluster.md`](edge-inference-cluster.md#1-hardware--os-decisions)
draws between imperative node bring-up and declarative in-cluster
reconciliation applies here. Decide explicitly whether migrations run as a
one-shot job gated by GitOps sync (see
[`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-gitops-reconciliation-model)) —
tracked in Git like everything else GitOps manages, but executed once
rather than continuously reconciled — or as a separate step outside that
loop. Whichever is chosen, a migration should not be something a
reconciler silently retries on every sync the way it would a Deployment
spec.

## Decision: rollback safety, assessed per migration

Not every migration is safely reversible — a dropped column's data is
gone once it's dropped, regardless of whether the column is added back.
Assess rollback safety for each migration individually before applying it
anywhere a rollback might actually be needed (e.g. before an
[archetype promotion](archetype-promotion-workflow.md) that might need to
revert), rather than assuming "we can always roll back" as a blanket
policy. For an irreversible migration, the safety net is a
point-in-time-recoverable backup taken immediately before applying it
(see the backup approach in
[`edge-inference-cluster.md`](edge-inference-cluster.md#4-core-software-role)),
not an assumed reverse migration that may not exist.

## Decision: tracking which schema version applies to which data

A model trained against one schema version's data shape may not be
directly reproducible once the schema has changed, unless you know which
version was in effect. Record the schema version alongside the training
data version already captured in a model's registry entry (see
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-model-registry-approach)) —
provenance that stops at "which dataset" without "which schema shape that
dataset was in" is incomplete once the schema has changed more than once.

## Adapt this to your setup — checklist

- [ ] Breaking changes use expand-contract, not an in-place swap, for any
      table with more than one independently-deployed consumer.
- [ ] Migration execution mechanism (GitOps-gated one-shot job vs.
      separate step) is chosen deliberately, not left to whatever a
      reconciler happens to do with a migration file it encounters.
- [ ] Rollback safety is assessed per migration, and an irreversible
      migration has a fresh backup taken immediately before it applies.
- [ ] Model registry entries record which schema version was in effect
      for their training data, not only which dataset version.
