# Degraded-Mode Operation and Reconciliation Workflow

## Purpose / scope

The shared infrastructure this repository's archetypes depend on — the
event bus and object storage described in
[`../ARCHITECTURE.md`](../ARCHITECTURE.md#how-the-archetypes-typically-communicate)
— can become unreachable from a given archetype without that archetype
losing power: a network partition, a slow link, or the shared
infrastructure itself being temporarily down. This document covers the
decisions in what a component should do *during* that condition (degraded
mode) and how state reconciles once connectivity returns. It is distinct
from the backup/disaster-recovery decisions in
[`edge-inference-cluster.md`](edge-inference-cluster.md#4-core-software-role),
which cover losing an archetype's data entirely — this document assumes
the data and the node are fine, only the network path to shared
infrastructure isn't.

Not every workload needs to be designed against this document. A workload
with no cross-archetype dependency (nothing it reads or publishes crosses
the event bus or shared storage) isn't affected by those specific paths
being unreachable, and applying these patterns to it anyway is pure added
complexity for no benefit — scope this document's decisions to what
actually has a cross-archetype dependency.

## Decision: producer behavior when the event bus is unreachable

**Bounded local buffering** — queue events locally, up to a defined size
or age limit, and drain the queue once connectivity returns — preserves
data that would otherwise be lost during a transient partition, at the
cost of needing local storage sized for the longest partition you intend
to tolerate and a defined backpressure policy once the buffer fills
(reject new events, or drop the oldest buffered ones — pick based on
whether recent or historical data matters more for that specific stream).

**Drop-on-disconnect** — simply discard events that can't be published —
is appropriate when the data is only valuable in near-real-time and a gap
in history is acceptable (e.g. a high-frequency metric where a later
reading supersedes the value of an unpublished earlier one), and is
significantly simpler to implement correctly than bounded buffering with
backpressure.

Choose per event stream, not once for the whole platform — a
detection-event stream feeding an audit trail (see
[`docs/model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md))
likely needs buffering; a live dashboard metric likely doesn't.

## Decision: consumer behavior when a dependency is unreachable

If a workload depends on shared object storage for something it needs at
the moment it needs it (e.g. a model artifact at inference start), decide
explicitly whether that dependency should be **pre-fetched and cached
locally ahead of need**, or **fetched on demand with a defined failure
behavior** if unreachable at that moment.

- Pre-fetching trades storage/staleness (the cached copy may lag the
  source) for availability during a partition — appropriate when the
  workload's own availability matters more than always using the
  absolute latest version of the dependency.
- Fetch-on-demand is simpler and always current, but means the workload's
  availability is now coupled to the shared dependency's availability —
  only acceptable if that coupling is itself acceptable for this workload.

Whichever is chosen, decide explicitly whether the workload should **fail
open** (continue operating on stale/cached/default data) or **fail closed**
(refuse to operate rather than risk operating on data that might be wrong)
when the dependency is unreachable and no usable cached copy exists. This
is a judgment call specific to the workload — a detection pipeline
continuing to run on a slightly stale model is usually acceptable; a
pipeline that would silently start making decisions with no model loaded
at all usually is not.

## Decision: idempotency and ordering on reconnect

A buffered producer draining its backlog after reconnect, or a consumer
re-subscribing and receiving redelivered events, breaks two assumptions
that are easy to accidentally rely on: strict ordering, and exactly-once
delivery. Design consumers to be **idempotent** (processing the same event
twice produces the same result as processing it once — typically via a
stable event identifier and a dedupe check) rather than assuming the
underlying transport guarantees no duplicates. Where ordering matters
(e.g. a later state update should not be overwritten by a delayed earlier
one arriving after it), carry an explicit version or timestamp in the
event itself and apply updates based on that, not on arrival order.

## Decision: conflict resolution for state modified during a partition

If the same logical state could be modified independently in more than
one place while partitioned from each other (e.g. two archetypes each
locally caching and locally updating something that's supposed to be
shared), reconnection surfaces a conflict that has to be resolved somehow.
Options, roughly in order of increasing safety and decreasing simplicity:

- **Last-write-wins**, using a trustworthy timestamp or version counter —
  simplest, but silently discards one side's update. Acceptable when
  losing the "losing" update is genuinely low-cost.
- **Merge at the data-structure level** (e.g. a data type designed so
  concurrent updates from two sources combine deterministically without a
  central arbiter) — avoids silent data loss, at the cost of constraining
  which data types and update patterns you can use this way.
- **Reject and require manual reconciliation** — refuse to auto-resolve,
  surface the conflict for a human or an explicit reconciliation process
  instead. Appropriate when an incorrect automatic merge would be worse
  than an operator having to look at it.

If nothing in your platform can actually be modified independently in two
places at once (e.g. every piece of state has exactly one archetype that's
allowed to write it), this decision doesn't apply — confirm that's
actually true before skipping it, rather than assuming it.

## Decision: detecting partition vs. transient slowness

A naive single-timeout health check flaps under ordinary network jitter,
producing false "partitioned" signals that are worse than not checking at
all (see the observability archetype's cross-cluster health view in
[`edge-observability-cluster.md`](edge-observability-cluster.md#4-core-software-role)
for where this signal typically surfaces). Require a small number of
consecutive failed checks over a defined window before declaring a
dependency partitioned, and make that threshold visible/configurable
rather than a hidden constant — the right threshold depends on your actual
network's normal jitter, which this document can't specify for you.

## Illustrative snippet

```python
# Illustrative only — adapt to your own event schema and storage. Not a
# deployable consumer.

seen_event_ids: set[str] = set()  # replace with a durable dedupe store
# for anything beyond a single-process, best-effort example

def handle_event(event: dict) -> None:
    event_id = event["id"]
    if event_id in seen_event_ids:
        return  # idempotent: already processed, redelivery after reconnect
    seen_event_ids.add(event_id)
    apply_update(event)  # apply_update should itself use the event's own
    # version/timestamp field to resolve ordering, not arrival order
```

## Adapt this to your setup — checklist

- [ ] Confirmed which workloads actually have a cross-archetype
      dependency; scoped this document's decisions to those only.
- [ ] Chosen buffer-vs-drop per event stream, not once for the platform,
      and sized any local buffer to a defined maximum partition duration.
- [ ] Chosen pre-fetch-and-cache vs. fetch-on-demand per dependency, and
      documented fail-open vs. fail-closed behavior for each.
- [ ] Consumers are idempotent against redelivered/duplicate events and
      order updates by an explicit version/timestamp, not arrival order.
- [ ] Chosen a conflict-resolution approach for any state that can be
      modified from more than one place — or confirmed none exists.
- [ ] Partition-detection uses a debounced threshold tuned to your actual
      network, not a single naive timeout.
