# Time Synchronization Workflow

## Purpose / scope

Several documents in this repository assume events carry a trustworthy
timestamp: time-series storage in
[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md),
last-write-wins conflict resolution in
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md#decision-conflict-resolution-for-state-modified-during-a-partition),
and decision-record logging in
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-what-to-log-for-post-hoc-auditability).
None of them address where that timestamp actually comes from, or how
much it can be trusted, on edge hardware that doesn't have the reliable
clock a cloud VM takes for granted. This document covers that gap.

## Decision: clock source

**Hardware RTC with battery backup** keeps reasonably accurate time across
power loss without needing network connectivity to recover it — worth the
added hardware cost when a node needs to produce trustworthy timestamps
before it has managed to reach any time source over the network (e.g.
immediately after a cold boot during a partition).

**NTP-only, no RTC** is cheaper but means a node's clock resets to an
arbitrary point (epoch, or build time) on every boot until its first
successful sync — acceptable only if you've confirmed nothing that node
produces before first sync is trusted for anything ordering- or
audit-sensitive (see the fail-closed option below).

**A GNSS/GPS-disciplined clock**, if the node already has a GNSS receiver
for geospatial data (see
[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md)),
is often close to free to also use as a time source, and typically
provides better accuracy than network time sync without needing network
connectivity at all.

Choose per node class based on what that node's role actually requires,
not uniformly across the whole platform — an ordering-sensitive control
node likely needs more than a node only producing best-effort telemetry.

## Decision: tolerable drift

Define an explicit bound on how much clocks are allowed to disagree
between any two nodes whose timestamps might be compared to each other
(e.g. for last-write-wins conflict resolution). This bound is a real
number you have to pick for your own hardware and sync frequency, not a
given — and once picked, check it against every place in this repository
that compares timestamps across nodes: last-write-wins conflict resolution
is only as trustworthy as this bound is small relative to how close in
time two conflicting writes could plausibly occur. If concurrent writes
close enough in time to fall within your drift bound are plausible for
some piece of state, last-write-wins isn't a safe conflict-resolution
choice for that state — prefer one of the other options in
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md#decision-conflict-resolution-for-state-modified-during-a-partition)
instead.

## Decision: behavior before a node's clock is trustworthy

A node whose clock hasn't yet synced (fresh boot, dead RTC battery, no
network path to a time source yet) has two reasonable options, not a
default:

- **Fail closed** — refuse to publish timestamped events (or mark them
  explicitly unusable for ordering) until sync succeeds. Appropriate when
  a wrong timestamp would silently corrupt downstream ordering-sensitive
  logic, since a silently-wrong timestamp is worse than a delayed one.
- **Fail open with an explicit flag** — publish anyway, but carry a field
  marking the timestamp as not-yet-synced, so consumers can decide
  per-use-case whether to trust it. Appropriate when late data is worse
  than approximate data, and consumers are actually prepared to check the
  flag (a flag nothing reads provides no real protection).

## Decision: wall-clock timestamps vs. logical ordering

For ordering events that all originate from the same node or process,
consider a monotonic local counter or logical clock instead of a wall-clock
timestamp — it sidesteps clock-accuracy questions entirely for a case that
never actually needed wall-clock time, only "which of these two events
from me happened first." Reserve wall-clock timestamps for when you
genuinely need to correlate events against real-world time or against
events from an independently-clocked node — which is most of the cases
elsewhere in this repository (time-series storage, cross-node conflict
resolution), but not all.

## Decision: internal vs. external time source

Pointing every node directly at an external NTP source over the internet
ties time sync to the same connectivity that
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md)
already treats as unreliable. Prefer hosting an internal time source on
the observability archetype (see
[`edge-observability-cluster.md`](edge-observability-cluster.md#4-core-software-role),
which already hosts other platform-critical shared services) that itself
syncs externally when connectivity allows — so routine time sync only
requires reaching a service inside the platform, not the internet, and
degrades independently of whatever else connectivity loss is affecting.

## Adapt this to your setup — checklist

- [ ] Clock source chosen per node class, based on what that node's role
      actually requires trustworthy time for.
- [ ] An explicit drift bound is defined and checked against every
      cross-node timestamp comparison used elsewhere in this repository,
      especially last-write-wins conflict resolution.
- [ ] Fail-open vs. fail-closed behavior before first sync is a deliberate
      choice, and if fail-open, confirmed that consumers actually check
      the not-yet-synced flag.
- [ ] Same-node event ordering uses a monotonic/logical clock where
      wall-clock accuracy was never actually needed.
- [ ] Time sync depends on reaching an internal source first, not directly
      on external connectivity.
