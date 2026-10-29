# Resource-Constrained Operation Workflow

## Purpose / scope

Edge hardware runs into CPU, memory, power, and thermal ceilings that
cloud-style elastic scaling doesn't have to deal with — there is often no
"add another node" option available in the moment a ceiling is hit. This
document covers the decisions in what a node or workload should do when
running under real resource pressure, short of the node failing outright.
It complements
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md),
which covers connectivity loss, and
[`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md),
which covers adversarial conditions — this document is about accidental,
ordinary resource scarcity.

## Decision: declared priority under CPU/memory pressure

Left undeclared, which workload gets starved first under resource pressure
is whatever the scheduler or OS happens to pick — not necessarily the
workload you'd actually want to sacrifice. Declare priority explicitly
(e.g. resource requests/limits plus a priority mechanism your orchestrator
supports) so that, under pressure, lower-priority workloads are throttled
or evicted before higher-priority ones, rather than contention being
resolved arbitrarily.

- In the two-stage inference pattern from
  [`edge-inference-cluster.md`](edge-inference-cluster.md#4-core-software-role),
  the real-time detection stage is usually the one worth prioritizing over
  the async enrichment stage — enrichment falling behind under pressure
  degrades gracefully (a growing backlog), while the real-time stage
  falling behind may not.
- Decide this per workload, not once for the whole node — a workload with
  no real-time requirement doesn't need priority over anything.

## Decision: how a workload degrades under its own resource ceiling

Once a workload itself is resource-constrained (not competing with other
workloads, but genuinely out of headroom), pick one of these deliberately
rather than letting it crash-loop into the ceiling repeatedly:

- **Shed load** — stop doing the lowest-priority portion of the work
  entirely (e.g. skip the heavier enrichment step and only run the
  lightweight real-time step) until pressure eases.
- **Reduce fidelity** — switch to a smaller/faster model variant or a
  lower-resolution input under pressure, rather than running the full
  model or nothing. Requires having a reduced-fidelity variant available
  in the first place, which is a design decision to make ahead of time,
  not something to improvise during an incident.
- **Apply backpressure** — let work queue up locally (see the buffering
  decision in
  [`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md#decision-producer-behavior-when-the-event-bus-is-unreachable))
  and accept increased latency, if some latency increase is genuinely
  tolerable for this workload and the queue is bounded.

Whichever is chosen, a workload that has no degraded mode at all — it
either runs at full capability or crashes — should be flagged as a
deliberate choice (acceptable when full-capability-or-nothing is really
the right behavior) rather than an oversight.

## Decision: power-threshold shedding vs. running until shutdown

For battery- or otherwise power-constrained nodes, define explicit power
thresholds that trigger workload shedding (stop non-essential work, flush
any buffered state) *before* a hard, uncontrolled shutdown — not only a
single "shut down now" threshold. An uncontrolled power loss is worse for
state consistency than a controlled shed-then-shutdown sequence: it can
leave a workload mid-write, whereas a controlled sequence gives it a
chance to reach a consistent stopping point first (see the recoverability
and state-consistency reasoning in
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md)).
If the hardware has no meaningful battery/UPS runtime to act within, this
decision doesn't apply — treat power loss as an ordinary crash instead.

## Decision: thermal throttling awareness

If accelerator hardware runs in a passively-cooled or non-climate-
controlled enclosure, decide explicitly whether workloads need to detect
and adapt to thermal-throttling-induced throughput drops (treating reduced
throughput as an expected, handled condition — e.g. by applying the same
shed/reduce-fidelity choices above) or whether the deployment environment
is climate-controlled enough that this is a non-issue. Don't assume the
latter by default for edge hardware; confirm it.

## Decision: how much headroom to reserve

Provisioning every node to run at full utilization under normal
conditions leaves nothing in reserve to absorb another node's workload
during that node's outage, or to absorb a load spike. Reserving explicit
headroom (running below full capacity so there's room to take on more)
costs real hardware/power that a resource-constrained edge deployment may
not have to spare — this is a genuine trade-off specific to edge AIoT
platforms, not a solved problem the way it can feel in a cloud environment
with effectively elastic capacity. Decide the headroom target
deliberately, based on what failure scenarios you actually intend to
absorb without degradation (see
[`edge-inference-cluster.md`](edge-inference-cluster.md#4-core-software-role)
for the redundancy this headroom would actually be used for), rather than
defaulting to either extreme (zero headroom, or over-provisioning "to be
safe" without a specific scenario in mind).

## Illustrative snippet

```yaml
# Illustrative only — adapt resource values and priority mechanism to your
# own orchestrator and hardware. Not a deployable manifest.
# Sketches declaring the real-time stage as higher priority than the
# async enrichment stage under the same node's resource pressure.

# real-time detection workload
resources:
  requests: { cpu: "500m", memory: "256Mi" }
  limits:   { cpu: "1",    memory: "512Mi" }
priorityClassName: "high-priority"   # orchestrator-specific mechanism

# async enrichment workload
resources:
  requests: { cpu: "250m", memory: "512Mi" }
  limits:   { cpu: "2",    memory: "2Gi" }
priorityClassName: "low-priority"    # evicted first under pressure
```

## Adapt this to your setup — checklist

- [ ] Declared explicit priority between workloads sharing a node, rather
      than leaving contention to be resolved arbitrarily.
- [ ] Chosen a degradation strategy (shed / reduce fidelity / backpressure)
      per workload, and flagged any workload with no degraded mode as a
      deliberate choice.
- [ ] Defined power-threshold shedding ahead of hard shutdown, if the
      hardware has meaningful battery/UPS runtime to act within.
- [ ] Decided explicitly whether thermal throttling is a condition
      workloads must handle, based on the actual deployment enclosure.
- [ ] Chosen a headroom target based on a specific failure/spike scenario,
      not a default of zero or "as much as possible."
