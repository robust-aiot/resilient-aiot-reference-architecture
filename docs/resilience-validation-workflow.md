# Resilience Validation Workflow

## Purpose / scope

Every other document in this repository describes a resilience mechanism's
*design* — a fail-safe state, a drift-detection signal, a backpressure
policy, a watchdog. None of them address how you'd verify that a built
mechanism actually behaves as designed. An "adapt this to your setup"
checklist item like "confirmed X" is only as trustworthy as how it was
confirmed — and for most of the mechanisms in this repository, the honest
way to confirm them is to deliberately induce the condition they're
designed against and observe what actually happens. This document covers
that: what to inject, where, what counts as a pass, and how often.

This document is about validating your own implementation of the patterns
elsewhere in this repository — it is not itself a benchmarking framework.
Quantified comparisons across implementations belong in the companion
`resilient-aiot-synthetic-benchmarks` repository referenced in
[`../README.md`](../README.md); this document is about the narrower
question of whether *your specific* mechanism does what you built it to
do.

## Decision: what to inject, mapped to what it validates

Each fault-injection scenario should target a specific claim made
elsewhere in this repository, not exercise the system generically:

- **Network partition** a node or archetype from the shared event
  bus/object storage — validates the buffering, fail-open/fail-closed, and
  idempotent-reconnect claims in
  [`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md).
- **Resource exhaustion** (CPU, memory, or a simulated power-threshold
  event) — validates the priority, degradation-strategy, and
  power-shedding claims in
  [`resource-constrained-operation-workflow.md`](resource-constrained-operation-workflow.md).
- **Simulated compromise signals** (without actually compromising
  anything — e.g. deliberately introducing config drift, or an
  unauthorized process/connection in a controlled test environment) —
  validates the detection and containment claims in
  [`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md),
  most directly whether GitOps drift alerting actually fires.
- **Injected clock skew** — validates the drift-bound and conflict-
  resolution assumptions in
  [`time-synchronization-workflow.md`](time-synchronization-workflow.md).
- **Killing the controlling process for an actuator** — validates the
  watchdog and fail-safe claims in
  [`actuation-and-fail-safe-workflow.md`](actuation-and-fail-safe-workflow.md).
  Only ever run this against a real actuator with the physical fail-safe
  consequence understood and accepted in advance, or against a simulated
  actuator during development — not against production hardware without
  that understanding in place.

## Decision: where to run fault injection

Never inject against an archetype serving a workload you can't afford to
disrupt, without a defined blast-radius bound and an abort plan decided
before starting, not improvised during the exercise. A reasonable
progression: validate a mechanism against
[Archetype A](edge-ai-node-cluster.md) first (already designed to tolerate
instability, per
[`ARCHITECTURE.md`](../ARCHITECTURE.md#archetype-a--edge-ai-node-early-stage-experimentation)),
or a non-production instance of the target archetype, before exercising it
against a live production instance of
[Archetype C](edge-inference-cluster.md) — and only do the latter once
you have enough confidence in the mechanism and a rehearsed abort path.

## Decision: what counts as a pass

A test that only checks "did the system stay up" is weaker than one that
checks the *specific claimed behavior* — define the falsifiable
expectation before running the test, not after observing what happened.
For example, validating the actuation fail-safe claim isn't "the actuator
didn't do something obviously wrong"; it's "the actuator reached its
documented fail-safe state within the watchdog's timeout window, and that
transition was logged with the same rigor as a normal decision record"
(see the logging requirement in
[`actuation-and-fail-safe-workflow.md`](actuation-and-fail-safe-workflow.md#decision-watchdog-on-positive-confirmation-not-on-explicit-failure)).
A vague expectation makes any outcome look like a pass.

## Decision: manual exercises vs. continuous automated injection

**Scheduled manual exercises** ("game days") are lower-investment to
start, build institutional knowledge of how the system actually behaves
under a given fault, and can rehearse the human side of a mechanism (e.g.
testing whether reviewers in
[`human-escalation-workflow.md`](human-escalation-workflow.md) actually
respond within the expected window) — something a fully automated test
can't exercise.

**Continuous/automated fault injection** catches regressions as the
platform evolves, without waiting for the next scheduled exercise, but
requires real investment to build safely and requires the platform to
already be resilient enough that the injection itself doesn't become a new
source of unplanned outages.

Start with manual, scheduled exercises; move toward automation for
mechanisms that have already been validated manually and are stable enough
that automated injection is itself low-risk — not as the first step for a
newly-built mechanism.

## Decision: recording results

Track each validation exercise's outcome (pass/fail against its specific,
predefined expectation) over time, not just informally in whoever
happened to run it — the same auditability reasoning that applies to
runtime decisions elsewhere in this repository applies to the claims about
those decisions' correctness. When a validation fails, treat it as a
signal to investigate which is actually wrong — the implementation, or the
documented decision itself — rather than declaring the mechanism validated
regardless, or fixing the implementation without checking whether the
original decision documented in this repository needs to be revised too.

## Adapt this to your setup — checklist

- [ ] Each fault-injection scenario targets a specific claim in a specific
      document, not a generic "see what breaks" exercise.
- [ ] Blast radius and an abort plan are defined before starting, and
      earlier-stage archetypes are validated before production instances
      of later-stage ones.
- [ ] Pass/fail criteria are specific and falsifiable, written before the
      exercise runs.
- [ ] Started with manual, scheduled exercises; automated only mechanisms
      already validated manually and stable enough for it.
- [ ] Validation outcomes are tracked over time, and a failure triggers
      investigating whether the implementation or the documented decision
      is what actually needs fixing.
