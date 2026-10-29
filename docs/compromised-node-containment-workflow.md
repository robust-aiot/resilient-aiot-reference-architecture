# Compromised-Node Containment Workflow

## Purpose / scope

The other resilience workflows in this repository mostly assume an honest
failure: a node crashes, loses power, or loses network connectivity, and
either recovers or is rebuilt. A compromised node is a different problem —
it may keep running, keep reporting healthy, and actively work against
detection or containment. This document covers the decisions specific to
that difference: how detection signals differ, how containment must
assume the node itself is untrustworthy, and how response differs from a
routine restart.

This is a containment and response document, not a general host-hardening
guide — it assumes a node has already been (or may have been) compromised,
and focuses on limiting and recovering from that, not on the separate,
larger topic of preventing compromise in the first place.

## Decision: detection signals

**Drift from GitOps-declared state** is a detection signal you likely
already have for free once the reconciliation model in
[`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-gitops-reconciliation-model)
is in place: if the reconciler doesn't just silently correct drift but
also alerts when it finds workloads or configuration on a node that don't
match the Git-declared state, that alert is a meaningful compromise
signal, not just a config-hygiene one — an honest failure doesn't usually
produce an unexplained deviation from declared state; an attacker
introducing their own workload does.

**Behavioral/anomaly signals** (unexpected outbound network connections,
resource usage inconsistent with the node's declared workload, processes
that don't correspond to any declared workload) catch what drift-detection
alone won't — a compromise that doesn't touch declared Kubernetes state at
all, e.g. one that operates entirely inside an already-running,
otherwise-legitimate container. This requires a monitoring signal beyond
what the observability archetype's routine health/metrics scraping
typically covers (see
[`edge-observability-cluster.md`](edge-observability-cluster.md#4-core-software-role));
decide explicitly whether you need it and what it costs to run, rather
than assuming routine metrics collection already provides it.

## Decision: containment must not depend on the node's cooperation

Ordinary failure handling can assume a struggling node will still respond
to a graceful shutdown request, or that its self-reported status is
accurate. Containment of a *possibly compromised* node cannot make that
assumption — design containment mechanisms that work without the node's
cooperation:

- **Default-deny network policy with explicit allow rules**, rather than
  default-allow, so a compromised node can't originate arbitrary outbound
  connections even if every in-node control has been bypassed. This is a
  property of the network layer, not the node, so it holds regardless of
  what's actually running on the node.
- **Per-node/per-workload credentials scoped to least privilege**, rather
  than broad shared credentials — see the registry-pull-credential scoping
  decision in
  [`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-internal-registry-and-internal-git-host-credentials).
  This bounds what a compromised node's *own* credentials can reach,
  independent of whether the node itself can be trusted to self-report.
- **Ability to isolate a node from the network entirely from outside the
  node** (e.g. a network-policy or switch-level action, not a command sent
  to the node asking it to stop), so containment doesn't depend on the
  compromised node executing that command honestly.

## Decision: rebuild, don't trust a return to "clean"

A node suspected of compromise should not be returned to service by
restarting its workloads or clearing an alert — rebuild it from a known
clean state instead: re-image the OS and re-provision via whatever process
this archetype's playbook already defines (see the imperative
provisioning decision in
[`edge-inference-cluster.md`](edge-inference-cluster.md#1-hardware--os-decisions)),
then let GitOps reconciliation restore its declared workloads from Git.
This is the same rebuild path already relied on for routine node
replacement — the resilience property "a rebuilt node reconstructs its
state from Git" (see
[`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-gitops-reconciliation-model))
does double duty here as a compromise-recovery mechanism, not just a
hardware-replacement one.

## Decision: credential rotation scope after a suspected compromise

Rotate every secret the affected node had the ability to decrypt or
otherwise access — not only credentials visibly used by the workload that
triggered the alert. This is exactly why the per-cluster (rather than
platform-wide shared) key-scoping decision in
[`gitops-and-secrets-workflow.md`](gitops-and-secrets-workflow.md#decision-secrets-encryption-approach)
matters for containment, not only for routine operations: it bounds
rotation scope to one cluster's secrets instead of forcing a rotation of
every secret on the entire platform after a single node's compromise.

## Decision: what counts as trustworthy evidence for the incident review

Logs and state read from the potentially-compromised node itself are not
trustworthy evidence once compromise is suspected — a sufficiently capable
attacker can alter or fabricate node-local logs. Prefer the aggregated,
centrally-collected view from the observability archetype (see
[`edge-observability-cluster.md`](edge-observability-cluster.md#4-core-software-role))
as the source of truth for incident review, since altering it requires
compromising a separate system, not just the node under review — and treat
any discrepancy between the node's own account of events and the
aggregated view as itself informative.

## Adapt this to your setup — checklist

- [ ] GitOps reconciliation alerts on drift, not just silently corrects
      it, so drift also serves as a compromise-detection signal.
- [ ] Decided explicitly whether anomaly/behavioral detection beyond
      routine metrics is needed, and what it costs to run.
- [ ] Network containment (default-deny + explicit allow) works without
      requiring the affected node's cooperation.
- [ ] Per-node/per-workload credentials are scoped narrowly enough that a
      single compromised node's credentials don't reach the whole
      platform.
- [ ] Response procedure is "re-image and reconcile from Git," not
      "restart and clear the alert."
- [ ] Credential rotation scope after an incident is defined as
      "everything the affected node/cluster could access," not just the
      credential visibly involved.
- [ ] Incident review relies on the aggregated observability view, not
      the affected node's own local logs, as the trustworthy record.
