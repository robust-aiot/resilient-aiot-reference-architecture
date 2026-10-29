# Human Escalation Workflow

## Purpose / scope

Two existing documents mention routing a decision to a human without
defining how that routing works:
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-explainability-approach)
mentions generating explanations "for the subset of decisions that need
them (e.g. those routed to human review)," and
[`degraded-mode-and-reconciliation-workflow.md`](degraded-mode-and-reconciliation-workflow.md#decision-conflict-resolution-for-state-modified-during-a-partition)
lists "reject and require manual reconciliation" as a conflict-resolution
option. This document covers the decisions in when an automated decision
should be escalated to a human instead of acted on autonomously, what
happens while waiting, and what the escalation path itself has to
guarantee to be a meaningful check rather than a rubber stamp.

If nothing in your platform ever needs a human in the loop — every
decision is either fully autonomous or handled by the fail-safe mechanisms
in
[`actuation-and-fail-safe-workflow.md`](actuation-and-fail-safe-workflow.md) —
this document doesn't apply.

## Decision: what triggers escalation

**Confidence/uncertainty threshold** — if the model produces a usable
confidence signal, route decisions below a defined threshold to a human
rather than acting on them autonomously. Requires the model to actually
produce a meaningful confidence signal in the first place; not every model
type does, and a poorly-calibrated confidence score is worse than none,
since it creates false assurance about which decisions are actually safe
to automate.

**Rule-based mandatory categories** — certain categories of decision
escalate unconditionally regardless of confidence (e.g. anything that
would move an actuator toward its fail-*unsafe* direction, or anything a
compliance requirement specifically names). This catches high-consequence
decisions a confidence score alone might rate as "confident" but which
still warrant a human regardless.

**Sampling** — route a random subset of decisions for review independent
of any single decision's assessed risk, as an ongoing quality check on the
automated path itself (including on whether the confidence threshold above
is actually well-calibrated) rather than only reacting to decisions that
already look risky.

These three are complementary, not alternatives — combine them rather than
picking one.

## Decision: behavior while awaiting a human response

A decision awaiting human review needs a defined behavior for the waiting
period, with an explicit, bounded timeout — not an indefinite hold and not
silent fallback to autonomous action. If the decision would drive an
actuator, this is the fail-safe-hold behavior from
[`actuation-and-fail-safe-workflow.md`](actuation-and-fail-safe-workflow.md#decision-define-an-explicit-fail-safe-state-per-actuator)
— the escalation trigger is simply one more reason to enter that state,
not a separate mechanism. For a purely informational decision, the
equivalent is holding the output rather than delivering it until reviewed.

Decide the timeout behavior explicitly: on timeout, default to fail-safe
(nothing happened, safely) rather than proceeding autonomously anyway —
proceeding on timeout defeats the purpose of having required a human in
the first place, unless you have a specific, documented reason a
particular decision class is safe to fall back to autonomous action on
timeout.

## Decision: what the reviewer needs to make a real decision

Don't route a decision to a human without also providing the explanation
artifact described in
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-what-to-log-for-post-hoc-auditability)
(attribution scores, retrieved context, or whatever your explainability
approach produces) alongside the raw output. A human asked to approve or
reject a decision with no more information than the model itself had
access to is not providing a meaningful check — they're rubber-stamping,
which is worse than not having the review step at all, since it creates
the appearance of oversight without the substance.

## Decision: logging the human's decision

Record the reviewer's decision (approve / override / reject) and their
identity alongside the original AI decision record, with the same rigor
described in
[`model-provenance-and-explainability-workflow.md`](model-provenance-and-explainability-workflow.md#decision-what-to-log-for-post-hoc-auditability) —
an escalation path that isn't itself audited defeats much of the point of
having one, and an override in particular (a human disagreeing with the
model) is exactly the kind of event worth being able to review later.

## Decision: escalation rate and reviewer capacity

Define the maximum escalation rate your available reviewers can actually
sustain, and decide what happens when that rate is exceeded — before it
happens in practice, not as an incident response the first time it does.
Two failure modes to avoid: an unbounded queue that leaves decisions stuck
in fail-safe hold far longer than intended, and reviewers who, faced with
more escalations than they can meaningfully evaluate, start approving
without real review (which silently converts your "human-in-the-loop"
system back into an unreviewed autonomous one, without anyone having
decided that). If escalation volume regularly exceeds capacity, that's a
signal to tighten the trigger criteria, not to let review quality degrade
silently.

## Illustrative snippet

```python
# Illustrative only — adapt threshold and timeout to your own setup.
# Not a deployable escalation service.

def route_decision(decision, confidence: float, mandatory: bool) -> str:
    if mandatory or confidence < CONFIDENCE_THRESHOLD or should_sample():
        enter_fail_safe_hold(decision)  # see actuation-and-fail-safe-workflow.md
        notify_reviewer(decision, explanation=get_explanation(decision))
        return "awaiting_review"  # timeout handled separately; defaults to
        # fail-safe, not autonomous action, if no response in time
    return "act_autonomously"
```

## Adapt this to your setup — checklist

- [ ] Escalation triggers combine a confidence threshold (if meaningful
      for your model type), mandatory rule-based categories, and a
      sampling baseline — not just one of the three.
- [ ] Waiting-period behavior is defined and bounded by an explicit
      timeout; the timeout default is fail-safe, not autonomous action,
      unless specifically justified otherwise.
- [ ] Reviewers receive the explanation artifact alongside the raw
      decision, not the raw decision alone.
- [ ] The reviewer's decision and identity are logged with the same rigor
      as the original AI decision record.
- [ ] A sustainable escalation rate is defined, and exceeding it tightens
      trigger criteria rather than silently degrading review quality.
