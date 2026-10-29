# Archetype Promotion Workflow

## Purpose / scope

Several documents in this repository refer to a workload "graduating" or
being "promoted" from
[Archetype A](edge-ai-node-cluster.md) to
[Archetype C](edge-inference-cluster.md) once it's stable enough for
production-like guarantees, without defining what that transition
actually involves. This document fills that gap: the criteria for
deciding a workload is ready, what has to change about it, how the cutover
itself happens, and what happens to the original on Archetype A
afterward.

## Decision: promotion criteria

Define an explicit gate rather than promoting on a vague sense of
readiness. A reasonable minimum bar, adapted to what actually matters for
your workload:

- Failures are no longer routine — Archetype A's fail-fast sandbox
  tolerates frequent breakage by design (see
  [`edge-ai-node-cluster.md`](edge-ai-node-cluster.md#4-core-software-role));
  a workload still breaking often hasn't earned production guarantees yet,
  regardless of how promising its output looks when it works.
- The workload actually needs what Archetype C provides — redundancy,
  rolling updates, multi-node scale (see
  [`edge-inference-cluster.md`](edge-inference-cluster.md)) — rather than
  being promoted by default once it's merely stable. A stable
  single-instance workload with no scale or continuity requirement may not
  need promotion at all; keeping it on lighter-weight infrastructure is a
  legitimate outcome, not a failure to graduate.
- Its resource profile and priority have been declared per
  [`resource-constrained-operation-workflow.md`](resource-constrained-operation-workflow.md#decision-declared-priority-under-cpumemory-pressure)
  rather than carried over from Archetype A's "don't bother hardening
  this" defaults.

## Decision: what carries over vs. what needs rework

Not everything about a workload's Archetype A configuration is valid
unchanged on Archetype C:

- **Secrets do not carry over as-is.** Per-cluster key scoping (see
  [`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-secrets-encryption-approach))
  means a secret encrypted for Archetype A's key is not decryptable by
  Archetype C's reconciler — re-encrypt for the target cluster's key as
  part of promotion, not as an afterthought once the workload fails to
  start on Archetype C.
- **GitOps manifests move, not copy-and-diverge**, if using the one-repo
  per-cluster-path layout from
  [`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-gitops-reconciliation-model)
  — e.g. moving from a path like `clusters/archetype-a/<workload>` to
  `clusters/archetype-c/<workload>` in a single commit, so the change is
  auditable as one event rather than an add-here/forgot-to-remove-there
  pair of commits.
- **Resource requests/limits and priority need Archetype-C-appropriate
  values**, not Archetype A's permissive defaults — see the previous
  section.
- **If the workload includes a trained model**, its registry entry (see
  [`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-model-registry-approach))
  should record the promotion itself — which specific experimentation-run
  version became the version now serving on Archetype C — so provenance
  doesn't silently break at the promotion boundary.

## Decision: cutover approach

**Hard cutover** (stop on Archetype A, start on Archetype C) is simplest
and appropriate when a brief gap in availability during the switch is
acceptable and the workload can't meaningfully run in two places at once
anyway (e.g. it drives a physical actuator with no safe way to
double-drive it).

**Parallel run** (run on both, compare outputs, only then stop Archetype
A) catches promotion mistakes before they're user-visible, at the cost of
running the workload twice for a period and needing a defined comparison
method — appropriate when a wrong output during promotion would be costly
and the workload is safe to run twice (e.g. it only produces
readings/predictions, without acting on the physical world).

**Staged/canary cutover** (route a growing fraction of real traffic to
Archetype C while Archetype A still handles the rest) bounds the blast
radius of a bad promotion to whatever fraction is currently on the new
side, at the cost of needing a traffic-splitting mechanism and, usually,
being only practical for workloads with many independent units of work
(e.g. many devices' streams) rather than one continuous process.

Pick based on how costly a bad cutover would be and whether the workload
can safely run twice — not by default to whichever is simplest to
implement.

## Decision: disposition of the Archetype A original

Decide explicitly what happens to the workload that stays behind on
Archetype A after promotion — don't leave it running by accident. Common
outcomes: tear it down once the promoted version is confirmed healthy on
Archetype C (avoids two copies silently consuming Archetype A resources
indefinitely), or deliberately keep a lighter version running as the
sandbox for the *next* iteration of that workload (a legitimate ongoing
use, but worth naming explicitly so it doesn't get mistaken for a stale
leftover during a later audit).

## Adapt this to your setup — checklist

- [ ] Promotion criteria are an explicit gate, not a vague "feels ready"
      judgment — and "doesn't need promotion" is an accepted outcome, not
      only "promote" or "keep experimenting."
- [ ] Secrets are re-encrypted for the target cluster's key as part of
      promotion, not discovered missing after cutover.
- [ ] GitOps manifests move as one auditable change, not add-then-forget.
- [ ] Resource requests/limits/priority are set for Archetype C, not
      carried over from Archetype A's permissive defaults.
- [ ] Any trained model's registry entry records the promotion event
      itself.
- [ ] Cutover approach (hard / parallel / staged) is chosen based on cost
      of a bad cutover and whether double-running is safe, not by default.
- [ ] Disposition of the Archetype A original is a deliberate decision,
      documented either way.
