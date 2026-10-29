# Edge Inference Cluster (Archetype C)

Playbook for the mature, multi-node inference archetype described in
[`../ARCHITECTURE.md`](../ARCHITECTURE.md). Workloads land here once
they've graduated out of [Archetype A](edge-ai-node-cluster.md) and need
production-like guarantees: health checks, rolling updates, redundancy.

Not a manifest set. Decision points, install order, and trade-offs only.

## 1. Hardware / OS decisions

**Decision: heterogeneous accelerator nodes by pipeline stage, not by
uniform node spec.** A mature inference cluster commonly ends up with
different accelerator types on different nodes — a capable general-purpose
accelerator node for larger models, and one or more cheaper,
special-purpose accelerator nodes (e.g. a dedicated detection accelerator)
for a specific, narrow, high-throughput task. Rather than fighting this
heterogeneity, design the pipeline around it: run cheap, high-throughput,
narrow inference (e.g. object detection) on the special-purpose
accelerators, and reserve the general-purpose accelerator for
heavier/less-frequent inference (e.g. a larger vision-language or LLM
model). See [`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md)
for the two-stage pattern this typically produces.

**Decision: node provisioning — declarative GitOps alone, or GitOps plus
an imperative provisioning tool.** GitOps tooling reconciles workloads
*inside* an already-running cluster well, but bare-metal node bring-up
(OS-level configuration, joining a node to the cluster, host package
management) is a different problem: reconciling against a target state
doesn't help when there's no running node to reconcile yet.

- If this archetype's node count grows steadily or nodes are re-imaged
  often, adopt a dedicated imperative provisioning tool (e.g. Ansible, or
  a cloud-init-based bring-up process if nodes support it) run once per
  node, before GitOps takes over — the up-front tooling cost pays off once
  manual bring-up would otherwise be repeated often enough to drift.
- If this archetype's node count is small and changes rarely, a
  documented, versioned manual checklist can be simpler than adopting a
  full provisioning tool — introduce the tool once manual bring-up
  actually becomes a bottleneck or a source of inconsistent nodes, not
  preemptively.

- Common OS-level gotchas worth checking explicitly for each new node
  joining this archetype (concrete examples — the actual list depends on
  your OS/distro):
  - Swap must usually be disabled for the container runtime to behave
    predictably.
  - Some kernels need an explicit cgroup boot-parameter change (e.g. to
    enable the memory cgroup controller) before joining — this may require
    a reboot mid-provisioning.
  - Some newer OS releases default to a firewall backend the container
    runtime's CNI doesn't yet support — check compatibility before
    joining, and pin to the compatible backend if needed.
- If several nodes must all reach a shared registry/database hosted on
  another archetype, confirm every node's `/etc/hosts` (or equivalent) and
  registry-mirror configuration are provisioned consistently — drift here
  produces node-specific, hard-to-reproduce pull failures.

**Adapt checklist — hardware/OS:**
- [ ] Mapped each accelerator type to the pipeline stage it's actually
      suited for, rather than treating all accelerator nodes as
      interchangeable.
- [ ] Chosen a node-bring-up approach (imperative tool or documented
      manual checklist) sized to this archetype's actual growth/re-imaging
      rate, and one declarative tool for in-cluster reconciliation;
      documented the handoff point between them.
- [ ] Checked OS-level cgroup/firewall/swap compatibility per node before
      joining, not after a failure.

## 2. Secrets-management setup

Same core decision as [Archetype A §2](edge-ai-node-cluster.md#2-secrets-management-setup)
applies, with one addition: back up the encryption key(s) for this
archetype to a location genuinely outside the platform (not just "on
another cluster") immediately after generating them — a key that is only
backed up on infrastructure this same platform manages is not resilient to
a whole-platform incident.

**Adapt checklist — secrets:**
- [ ] Encryption key(s) backed up to storage outside the platform itself.
- [ ] Any credential used for pulling from a shared registry hosted on
      another archetype is itself encrypted, not left in plaintext CI/CD
      or provisioning-tool configuration.

## 3. Networking

**Decision: network addressing consistency across heterogeneous nodes.**
When nodes are added over time (a normal pattern for a growing inference
cluster), it's easy for a newly-added node to end up on a different subnet
mask or VLAN than earlier nodes, producing intermittent connectivity that
is hard to diagnose. Verify network addressing explicitly as part of
node bring-up, not by inference from "the node joined the cluster
successfully."

**Decision: exposing an MCP or similar tool-serving endpoint.** If this
archetype exposes an agent-facing tool endpoint (see
[`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md)), treat it as a
sensitive, authenticated endpoint from the start — bearer-token or
equivalent auth, not open-by-default — since such an endpoint typically
allows querying (and potentially executing) operations against this
archetype's data.

**Adapt checklist — networking:**
- [ ] Verified subnet/VLAN consistency explicitly when adding a node, not
      just cluster-join success.
- [ ] Any agent-facing tool endpoint requires authentication before it is
      exposed on the network, not as a follow-up hardening step.

## 4. Core software role

Archetype C's defining characteristic is a **multi-stage inference
pipeline with redundancy and rolling updates**, roughly:

1. **Real-time detection stage** — narrow, high-throughput inference
   (e.g. object/event detection) running close to the sensor, publishing
   structured events to an event bus rather than writing directly to a
   database. See
   [`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md).
2. **Async enrichment stage** — a subscriber that consumes those events
   and runs heavier inference (e.g. a vision-language model, embeddings)
   on a subset of them, writing enriched results to durable storage. This
   split keeps the real-time stage's latency independent of the heavier
   model's latency.
3. **General-purpose model serving** — a shared inference runtime hosting
   a small set of general-purpose models (e.g. one or two LLMs, an
   embedding model), used by more than one downstream consumer rather than
   embedding a model directly in each service that needs it.
4. **Backup and disaster-recovery** — application-level backups (cluster
   workload state and PVC snapshots) *and*, if a stateful database runs
   here, database-native continuous backup/point-in-time-recovery tooling.
   These are complementary, not redundant: application-level backup tools
   typically don't understand database consistency, and database-native
   backup tools typically don't capture the surrounding cluster state.

**Trade-off — local backup vs. cross-cluster backup.** A frequent, purely
local backup schedule protects against accidental deletion/corruption
cheaply; a less-frequent, cross-cluster (offsite, relative to this
archetype) schedule protects against loss of the entire archetype's
hardware. Run both, on different schedules, rather than picking one — and
if a cross-cluster backup target bucket is shared with another backup
source (e.g. this archetype's backups and another cluster's backups
landing in the same bucket), require a distinguishing prefix per source to
avoid one overwriting or double-counting the other's objects.

**Adapt checklist — core software:**
- [ ] Split real-time and async-enrichment inference into separate stages
      connected by an event bus, not one monolithic inference path.
- [ ] Shared general-purpose models are served once and reused, not
      duplicated per consumer.
- [ ] Both local and cross-cluster backup schedules exist and are
      independently verified to actually run (not just configured).
- [ ] Any shared backup-bucket target uses a distinguishing prefix per
      source.

## Adapt this to your hardware — summary checklist

- [ ] Pipeline stages mapped to the accelerator each is actually suited
      for.
- [ ] Imperative provisioning / declarative reconciliation handoff point
      documented.
- [ ] Secrets keys backed up genuinely outside the platform.
- [ ] Network addressing verified explicitly per node, not inferred from
      cluster-join success.
- [ ] Agent-facing tool endpoints authenticated from the start.
- [ ] Local + cross-cluster backup schedules both running and verified.
