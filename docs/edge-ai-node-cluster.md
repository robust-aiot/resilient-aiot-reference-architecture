# Edge AI Node Cluster (Archetype A)

Playbook for the early-stage edge-AI experimentation archetype described in
[`../ARCHITECTURE.md`](../ARCHITECTURE.md). This is the archetype where
new sensing/inference workloads are prototyped on constrained,
often-accelerator-equipped edge hardware before they are stable enough to
promote to [Archetype C](edge-inference-cluster.md).

Not a manifest set. Decision points, install order, and trade-offs only.

## 1. Hardware / OS decisions

**Decision: heterogeneous vs. homogeneous node hardware.** Experimentation
clusters accumulate hardware opportunistically (whatever accelerator boards
are available), so expect heterogeneity: different generations of the same
accelerator family, or different accelerator vendors entirely, coexisting
in one cluster.

- If nodes span multiple generations of the same accelerator family, check
  vendor SDK/driver compatibility *before* assuming a workload is portable
  across nodes — a newer inference runtime container may simply not run on
  an older SDK/driver combination. Where that happens, either pin the
  affected workload to the compatible node(s) via node labels/taints, or
  push it to a node in another archetype whose SDK generation supports it.
- If nodes span multiple vendors, standardize at the orchestration layer
  (a lightweight Kubernetes distribution such as k3s that runs uniformly
  across architectures) and accept that accelerator-specific device
  plugins/runtimes will differ per node group.

**Decision: lightweight vs. standard Kubernetes distribution.**

- If nodes are genuinely resource-constrained boards and this archetype's
  hardware doesn't need to mirror a standard Kubernetes environment
  elsewhere in the platform, a lightweight, single-binary distribution
  (e.g. k3s) reduces control-plane footprint and is commonly available for
  both ARM and x86.
- If this archetype's nodes aren't actually resource-constrained, or if a
  workload under test depends on an admission controller, CSI/CNI plugin,
  or control-plane feature a lightweight distribution strips out, prefer a
  standard Kubernetes distribution instead — a mismatch here can hide
  compatibility problems that only surface once the workload is promoted
  to [Archetype C](edge-inference-cluster.md), which is a worse time to
  discover them.

- Trade-off: lightweight distributions typically ship a different default
  storage provisioner and load-balancer implementation than full
  Kubernetes; verify those defaults suit an experimentation cluster (they
  usually do — durability guarantees matter less here than in Archetype C).

**Decision: node roles.** Even a small cluster benefits from separating a
control-plane node (ideally the most reliable node available, not
necessarily the most powerful) from worker nodes that run experimental
workloads. If only one reliable node exists, colocating control-plane and
worker roles on it is an acceptable trade-off at this archetype's scale —
the resilience cost of a control-plane outage here is contained (see
[Archetype A's role](../ARCHITECTURE.md#archetype-a--edge-ai-node-early-stage-experimentation)).

**Adapt checklist — hardware/OS:**
- [ ] Inventory each node's accelerator generation and confirm SDK/driver
      versions before scheduling workloads across nodes.
- [ ] Decide storage provisioner and load-balancer defaults explicitly;
      don't assume they match a full Kubernetes distribution.
- [ ] Identify the most *reliable* (not most powerful) node for the
      control-plane role.

## 2. Secrets-management setup

**Decision: encrypted-secrets-in-Git vs. a running secrets-controller.**
Two common approaches: (a) encrypt secrets in the Git repository itself
(e.g. with SOPS + age or a KMS-backed key) and decrypt at reconcile time,
or (b) run a cluster-side controller (e.g. a sealed-secrets CRD) that only
the target cluster can decrypt.

- If minimizing the number of always-on cluster components matters more
  than in-cluster secret rotation ergonomics, prefer (a): no extra
  controller to keep patched, and secrets remain readable (in encrypted
  form) directly from the Git history.
  Adopting only one of the two approaches — rather than both — keeps the
  operational surface smaller and avoids ambiguity about which mechanism
  is authoritative for a given secret.
- If secrets need to be minted or rotated by in-cluster automation, (b) is
  usually the better fit.
- Whichever is chosen, use one encryption key per cluster/archetype
  instance, not one key shared across every cluster in the platform —
  otherwise a single key leak compromises every environment at once.

Illustrative key-scoping pattern (adapt path patterns and key identifiers
to your own tooling):

```yaml
# .sops.yaml — example only, not a real key
creation_rules:
  - path_regex: secrets/.*\.yaml$
    encrypted_regex: ^(data|stringData)$
    age: age1exampleplaceholderkeyidentifiernotreal00000000000000000
```

**Adapt checklist — secrets:**
- [ ] One encryption key per cluster instance; document where each key is
      backed up outside the cluster it protects.
- [ ] Decide encrypted-in-Git vs. in-cluster-controller once, and note the
      decision so it isn't silently re-litigated per-service later.
- [ ] Confirm the GitOps reconciler has (only) the decrypt capability it
      needs, not broader cluster-admin rights than required.

## 3. Networking

**Decision: stable service endpoints without a cloud load balancer.**
On bare-metal/edge hardware there is no cloud load-balancer to hand out
external IPs. A bare-metal load-balancer implementation that advertises a
pool of addresses from your local network range (e.g. an RFC 1918 `/24`)
onto the LAN is a common substitute.

- Reserve a small, documented address range outside your DHCP pool for
  this purpose so the load-balancer and DHCP server never collide.
- Keep the number of externally-advertised services small at this
  archetype — experimentation workloads rarely need a stable external
  endpoint; exposing only what genuinely needs one (e.g. a shared registry
  or database, if hosted here) reduces the surface that must be
  re-verified after network changes.

**Decision: ingress for HTTP(S) and any non-HTTP protocols.** A single
ingress controller can typically front HTTP(S) traffic; protocols like
MQTT need a raw TCP entrypoint instead of HTTP routing rules. Decide this
per-protocol rather than assuming one ingress mechanism covers everything
this archetype exposes.

**Adapt checklist — networking:**
- [ ] Reserve an address range for the load-balancer that cannot collide
      with DHCP.
- [ ] List every non-HTTP protocol you expose and confirm the ingress
      layer has an explicit entrypoint for each — don't assume HTTP
      routing covers it.

## 4. Core software role

Archetype A's defining workload is **experimentation**, not a fixed
service list. In practice this usually includes some combination of:

- An **IoT ingest path** for whatever sensors are attached to this
  archetype's hardware (see
  [`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md)).
- **Experiment tracking** for model training/evaluation runs, so results
  from short-lived experimentation Jobs survive the Job's lifetime.
- A **multimodal database** if the experimentation involves combining
  timeseries, graph, vector, or geospatial data (see
  [`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md)).

Trade-off: it is tempting to make Archetype A "production-grade" by adding
redundancy and backup schedules matching Archetype C. Resist this — the
whole point of this archetype is a low-cost, low-ceremony space to fail
fast. If a workload starts to need production-grade guarantees, that is
the signal to promote it to Archetype C rather than harden Archetype A in
place.

## Adapt this to your hardware — summary checklist

- [ ] Confirmed accelerator SDK/driver compatibility across every node
      before scheduling cross-node workloads.
- [ ] Chosen and documented one secrets-management approach; scoped one
      encryption key per cluster instance.
- [ ] Reserved a collision-free address range for the load-balancer.
- [ ] Confirmed every non-HTTP protocol has an explicit ingress entrypoint.
- [ ] Resisted adding production-grade redundancy to this archetype;
      promoted stabilized workloads to Archetype C instead.
