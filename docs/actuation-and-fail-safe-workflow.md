# Actuation and Fail-Safe Workflow

## Purpose / scope

Everything else in this repository mostly treats AI/IoT workloads as
observers: they sense, infer, and store, without directly changing the
physical world. Several documents mention actuators in passing — e.g. the
cutover-approach discussion in
[`archetype-promotion-workflow.md`](archetype-promotion-workflow.md#decision-cutover-approach)
notes that a workload "driving a physical actuator" can't safely run
twice — without addressing what changes about the rest of this
repository's decisions once a workload closes the loop back to hardware
that moves, heats, opens, or otherwise acts. This document covers that
gap: fail-safe defaults, interlocks independent of the AI decision path,
and how the general fail-open/fail-closed framing used elsewhere needs a
stricter default here.

If nothing in your platform actuates anything — every workload only
senses, infers, and stores — this document doesn't apply; don't add
interlocks and watchdogs to a pipeline that has nothing physical to
protect.

## Decision: define an explicit fail-safe state per actuator

"Hold the last command" is an implicit default many systems fall into
without deciding it — and it's only actually safe if the last command
remains appropriate for however long the fault that stopped new commands
lasts, which isn't guaranteed. Define, for every actuator, an explicit
physically-safe state to move to (not merely "stop," which is not always
the same as "safe") when its controlling pipeline becomes unavailable or
untrustworthy — unavailable via any of the mechanisms in
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md)
or
[`resource-constrained-operation-workflow.md`](resource-constrained-operation-workflow.md),
or untrustworthy via
[`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md).
What counts as "safe" is specific to the actuator (e.g. a valve's safe
state may be open for one system and closed for another) — this document
can't specify it for you, only that it must be decided explicitly rather
than defaulting to whatever "stop sending commands" happens to leave
behind.

## Decision: fail-open vs. fail-closed, revisited for actuation

The general fail-open/fail-closed framing in
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md#decision-consumer-behavior-when-a-dependency-is-unreachable)
was written for pure-sensing pipelines, where the trade-off is about data
availability: continuing on stale data vs. refusing to operate. For
actuation, the trade-off is physical, not informational, and the default
should lean further toward fail-closed (move to the defined fail-safe
state) rather than fail-open (keep acting on stale or uncertain input) —
continuing to act on data you no longer trust risks a physical
consequence, not just a stale answer. Fail-open for an actuator is only
justified when you can specifically argue that continuing the current
action is safer than stopping it (e.g. a damper mid-transition may be
safer left in place than forced to either extreme) — treat that as an
exception to justify per actuator, not the default framing carried over
unmodified from the sensing case.

## Decision: an interlock independent of the AI/inference decision path

A safety floor that lives in the same decision path as the AI/inference
logic controlling the actuator can be disabled by whatever disables that
logic — a bug, a resource-exhaustion failure mode from
[`resource-constrained-operation-workflow.md`](resource-constrained-operation-workflow.md),
or a compromise per
[`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md).
An interlock that can force the fail-safe state independent of that
path — ideally enforced at a layer the "smart" logic cannot itself
override — closes that gap. This matters specifically if any agent-facing
tool surface (see
[`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md)) could ever reach
an actuator, even indirectly: an interlock outside the agent's own
reasoning path is the only thing standing between a wrong or adversarial
tool call and a physical action, since the narrow-tool-and-authentication
protections in that document bound what an agent is *authorized* to
request, not what a determined failure could still cause.

## Decision: watchdog on positive confirmation, not on explicit failure

Require the controlling process to positively confirm "I am healthy and my
current decision is current" on a heartbeat, and treat the *absence* of
that heartbeat — not only an explicit failure signal — as the trigger for
fail-safe. This is the same principle as containment not depending on a
possibly-compromised node's cooperation (see
[`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md#decision-containment-must-not-depend-on-the-nodes-cooperation)):
a hung, resource-starved, or compromised controller may not reliably
signal that it has failed, but it can be expected to simply stop producing
a positive, timely heartbeat.

## Decision: independent rate/magnitude limiting on commands

Bound how much an actuator can move in a single command or time window at
a layer independent of the controlling logic's own request — regardless
of what the AI/inference path asks for. This is a cheap, independent
safety bound against a single wrong-but-confident decision (e.g. a bad
inference requesting a full-magnitude command), analogous to the
server-side timeout and result-row cap used to bound a single query in
[`graphrag-mcp-workflow.md`](graphrag-mcp-workflow.md#decision-exposing-raw-query-execution) —
same idea, applied to a physical actuator instead of a database query.

## Illustrative snippet

```python
# Illustrative only — adapt thresholds and fail-safe action to your own
# hardware. Not a deployable controller.

def watchdog_tick(last_heartbeat_at: float, now: float, timeout_s: float) -> None:
    """Absence of a positive heartbeat triggers fail-safe -- not only an
    explicit failure signal from the controller."""
    if now - last_heartbeat_at > timeout_s:
        move_actuator_to_fail_safe_state()  # defined per actuator, not "stop"
```

## Adapt this to your setup — checklist

- [ ] Every actuator has an explicit, documented fail-safe state — not an
      implicit "hold last command."
- [ ] Fail-open for an actuator is justified per-actuator as an exception,
      not carried over unmodified from a sensing pipeline's default.
- [ ] A safety interlock can force the fail-safe state independent of the
      AI/inference decision path, including from any agent-facing tool
      surface that could indirectly reach the actuator.
- [ ] Watchdog triggers on absence of a positive heartbeat, not only on an
      explicit failure signal from the controller.
- [ ] Command rate/magnitude is bounded independent of what the
      controlling logic requests.
