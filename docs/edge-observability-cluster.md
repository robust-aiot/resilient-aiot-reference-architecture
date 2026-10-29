# Edge Observability Cluster (Archetype B)

Playbook for the lightweight support/observability archetype described in
[`../ARCHITECTURE.md`](../ARCHITECTURE.md). This archetype is the
platform's monitoring, logging, and light support-services plane — the
one every other archetype has a (pull-direction) dependency on.

Not a manifest set. Decision points, install order, and trade-offs only.

## 1. Hardware / OS decisions

**Decision: undersized but highly available, not oversized but fragile.**
This archetype does not need powerful hardware — it needs to *stay up*.

- If nothing hosted here runs a quorum-based HA mechanism (e.g. an
  embedded consensus store backing the control plane or a clustered
  database), a single low-power node with off-platform backups may be
  enough — the availability bar is met by fast recovery, not by avoiding
  downtime entirely.
- If something here does run a quorum-based HA mechanism, use an odd node
  count sized to the concurrent node loss you want to tolerate without
  losing quorum (three tolerates one node down, five tolerates two, and so
  on) — this is the usual reason this archetype ends up with, e.g., three
  nodes rather than an arbitrary "small number."
- Whichever count is chosen, prefer low-power, homogeneous nodes over
  powerful or heterogeneous ones: homogeneity simplifies operations
  precisely because this archetype's job is to be boring and reliable, not
  to experiment.
- If this archetype's hardware has any single point of environmental
  failure the rest of the platform depends on (e.g. it hosts the internal
  Git server every other cluster's GitOps reconciler pulls from), pin that
  role to whichever node has the most reliable power path, and document
  the pin — don't leave it to scheduler chance.
- If the platform includes uninterruptible power monitoring, the node
  physically connected to the UPS's USB/serial interface must have that
  workload pinned to it (Kubernetes cannot migrate a USB-attached
  dependency to another node).

**Adapt checklist — hardware/OS:**
- [ ] Determined whether anything here runs a quorum-based HA mechanism,
      and sized node count accordingly (single node + backups, or an odd
      count matching the tolerated concurrent node loss).
- [ ] Pinned any workload with a physical hardware dependency (USB, GPIO)
      to the specific node it's wired to, and documented why.
- [ ] Identified which other archetypes have a hard dependency on this
      one being up, and sized redundancy accordingly.

## 2. Secrets-management setup

Same encrypted-in-Git-vs-in-cluster-controller decision as
[Archetype A §2](edge-ai-node-cluster.md#2-secrets-management-setup)
applies here — but with one addition specific to this archetype: if it
hosts the internal Git server other clusters' GitOps reconcilers pull
from, that Git server's own admin credentials and any internal
certificate-authority material become platform-critical secrets. Treat
them with the same (or higher) care as workload secrets, and back up the
encryption key(s) protecting them somewhere outside any cluster this
archetype's outage would take down.

**Adapt checklist — secrets:**
- [ ] Internal Git-server admin credentials (if hosted here) are encrypted
      and their key backed up outside this archetype.
- [ ] Internal CA material (if this archetype issues TLS certs for the
      platform) is backed up outside this archetype too — losing it means
      every cluster's ingress TLS breaks simultaneously.

## 3. Networking

**Decision: how far to expose this archetype's dashboards/endpoints.**
Health dashboards, metrics UIs, and log-search UIs are useful to expose on
the local network, but avoid exposing them to anything beyond it without a
deliberate access-control decision — they aggregate visibility into every
other archetype and are a high-value target if the platform is ever
reachable from outside the LAN.

**Decision: certificate authority scope.** If internal TLS is desired
platform-wide, issuing certificates from a single internal CA rooted in
this archetype (rather than per-cluster self-signed certs) means every
other archetype only needs to trust one CA certificate, at the cost of
this archetype's CA material becoming a single point of trust failure —
back it up accordingly (see §2).

**Adapt checklist — networking:**
- [ ] Decided and documented how far dashboards/UIs are exposed beyond the
      local network (default: not at all, without an explicit reason).
- [ ] If running an internal CA, confirmed every other archetype trusts it
      and that its material is backed up outside this archetype.

## 4. Core software role

This archetype's core responsibilities, roughly in dependency order:

1. **Internal Git hosting** (if the platform uses one) — the source every
   other archetype's GitOps reconciler pulls from. Because this creates a
   circular-looking dependency (this archetype's own GitOps reconciler
   also needs Git hosting), bootstrap order matters: this archetype's own
   manifests should be reconcilable even before the shared Git host is
   fully healthy, or via a documented manual bootstrap path.
2. **Metrics aggregation across clusters** — a time-series metrics backend
   here that *scrapes* (pull model) metrics endpoints in the other
   archetypes, rather than having other archetypes push into this one.
   Pull keeps this archetype from needing inbound network paths opened on
   every other archetype for every metric.
3. **Log aggregation** — a push-based log pipeline is more common here
   than pull, since logs are higher-volume and more naturally
   stream-oriented than periodic metric scrapes; that asymmetry (metrics:
   pull, logs: push) is a deliberate, reasonable default rather than an
   inconsistency.
4. **Cross-cluster health dashboard** — a single view aggregating simple
   endpoint/service health checks across every archetype, distinct from
   the detailed metrics/log systems, so there is one place to look first
   during an incident.
5. **Cross-cluster backup coordination** — even if each archetype runs its
   own backup schedule, aggregating backup-job health/metrics here gives
   one place to notice "Archetype C's backups silently stopped 3 days
   ago" instead of needing to check each cluster individually.

**Trade-off — stateful dashboards on constrained storage.** Dashboard
tools backed by a single-writer persistent volume can conflict with
rolling-update deployment strategies. If storage only supports
one-reader/one-writer semantics, prefer scale-to-zero-then-scale-up
redeploys over rolling updates for that component, or move to
storage that supports concurrent access if update-time downtime is
unacceptable.

**Adapt checklist — core software:**
- [ ] Decided a bootstrap path that doesn't require this archetype's own
      shared Git host to already be healthy.
- [ ] Confirmed metrics use pull and logs use push (or documented why not).
- [ ] Built one cross-cluster health view distinct from detailed
      metrics/logs.
- [ ] Verified the deployment strategy for any stateful dashboard tool
      matches what the underlying storage actually supports.

## Adapt this to your hardware — summary checklist

- [ ] Sized this archetype for uptime, not throughput.
- [ ] Pinned any physically-wired workload to its specific node.
- [ ] Backed up Git-hosting and CA material outside this archetype.
- [ ] Limited external exposure of aggregated dashboards deliberately.
- [ ] Verified bootstrap order doesn't create an unresolvable circular
      dependency on this archetype's own shared services.
