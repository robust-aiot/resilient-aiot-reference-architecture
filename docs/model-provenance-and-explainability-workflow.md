# Model Provenance and Explainability Workflow

## Purpose / scope

Once an inference pipeline exists (see
[`edge-inference-cluster.md`](edge-inference-cluster.md)), two related but
distinct questions follow: *where did this deployed model come from* (its
provenance — training data, code, and evaluation history), and *why did
this specific decision come out the way it did* (explainability, for one
inference call). This document covers the decisions in building both, and
how they connect to each other and to the ingest/storage patterns
described elsewhere in this repository.

## Decision: model registry approach

**A lightweight convention** (a fixed naming/tagging scheme on the object
storage already used for model artifacts — see
[`../ARCHITECTURE.md`](../ARCHITECTURE.md#how-the-archetypes-typically-communicate)
— plus a metadata file stored alongside each model artifact) is enough
when the number of models and training runs is small and a person can
reasonably keep track of what's deployed where.

**A dedicated model-registry service** (tracking versions, stages, and
metadata in a queryable store rather than files-by-convention) becomes
worth the added operational component once any of the following is true:
you have enough models/versions that "which version is deployed where" is
no longer answerable by convention alone, more than one person/team
deploys models and needs a shared source of truth, or you need
programmatic gating (e.g. a deployment pipeline that checks a model passed
evaluation thresholds before promoting it).

Whichever is chosen, the minimum provenance metadata worth capturing per
model version is: the training data version/identifier it was trained on,
the code/commit version that produced it, key hyperparameters, the
evaluation metrics and dataset used to compute them, and a timestamp. This
maps naturally onto the graph pattern in
[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md) — a
model version as a node, edges to the dataset version(s) it was trained
and evaluated on — if you already have that graph store in place;
otherwise a flat metadata record per version is sufficient on its own.

## Decision: linking a decision back to the model that made it

Every inference output needs a way to answer "which model version produced
this" after the fact. The cheapest mechanism: attach a model-version
identifier to every structured inference event at the point it's produced
(see the structured-event pattern in
[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md)),
rather than trying to reconstruct it later from deployment timestamps —
deployment history and event history drift apart quickly once rollbacks or
canary deployments are involved.

## Decision: explainability approach

**Inherently interpretable models** (e.g. a decision tree or a small
linear model over engineered features) are explainable by construction —
prefer one when the task doesn't require a more complex model's accuracy,
since it sidesteps the explainability problem entirely rather than solving
it after the fact.

**Post-hoc explanation methods** (e.g. feature-attribution techniques
applied to a trained model) are necessary once model complexity rules out
interpretability by construction. These require budgeting the extra
compute cost of generating an explanation into your latency budget — if
this archetype's real-time stage (see
[`edge-inference-cluster.md`](edge-inference-cluster.md#4-core-software-role))
can't absorb that cost, generate explanations only for the subset of
decisions that need them (e.g. those routed to human review, or sampled
for audit) rather than for every decision.

**"Explain via retrieval"** is a distinct pattern that applies specifically
to retrieval-augmented systems (see
[`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md)): the retrieved
context that grounded a generated answer *is* a natural explanation
artifact, if you record which context items were actually used. This is
cheaper than post-hoc attribution but only covers the retrieval step, not
reasoning the model does beyond what was retrieved.

## Decision: what to log for post-hoc auditability

A decision record — logged for every inference decision, or a sampled
subset if full logging is too costly — should include: the model-version
identifier, the output produced, any explanation artifact (attribution
scores, or retrieved-context identifiers), and a timestamp. Whether to log
the *input* itself, versus only a reference or hash of it, is a genuine
trade-off:

- Logging the raw input maximizes what can be reconstructed during an
  audit or incident review.
- Logging only a reference/hash (with the raw input retained separately
  under its own, possibly shorter, retention policy — or not retained at
  all) reduces how much sensitive data a decision log itself becomes
  responsible for protecting. This matters especially where inputs may
  contain personal or sensitive data — see
  [`privacy-preserving-training-workflow.md`](privacy-preserving-training-workflow.md)
  for the training-data side of that same tension.

Default to the reference/hash approach unless a specific audit requirement
demands raw-input retention; it's easier to extend retention later than to
undo having logged raw sensitive input for longer than necessary.

## Illustrative snippet

```json
// Illustrative only — adapt field names and storage target to your own
// setup. Not a deployable schema.
{
  "decision_id": "example-only-not-a-real-identifier",
  "model_version": "<MODEL VERSION IDENTIFIER>",
  "input_ref": "sha256:<hash of input, not the raw input>",
  "output": { "...": "model-specific output shape" },
  "explanation_ref": "<attribution artifact id, or list of retrieved context ids>",
  "observed_at": "2026-01-01T00:00:00Z"
}
```

## Adapt this to your setup — checklist

- [ ] Chosen a model registry approach sized to actual model/team count,
      not adopted a full registry service preemptively.
- [ ] Every inference event carries the producing model's version
      identifier at creation time.
- [ ] Chosen an explainability approach appropriate to the model type in
      use, and budgeted its cost into the relevant archetype's latency
      target if generated per-decision.
- [ ] Decided, deliberately, whether decision logs store raw input or only
      a reference/hash — and documented why.
