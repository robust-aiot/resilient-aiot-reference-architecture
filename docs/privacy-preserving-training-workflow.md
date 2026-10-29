# Privacy-Preserving Training Workflow

## Purpose / scope

Where training data derives from real sensors observing real environments
— potentially including people — protecting the *content* of that data is
a different concern from where it's physically processed (data
sovereignty, covered in
[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md)).
This document covers the decisions in training a model without exposing
more of that content than necessary, to the training pipeline itself or to
anyone who later inspects the trained model or its outputs.

## Decision: centralized vs. federated training

**Centralized training** (moving training data to wherever training
happens — typically the archetype with the most compute available, see
[`edge-inference-cluster.md`](edge-inference-cluster.md)) is simpler to
build and operate, and is appropriate when the data is allowed to leave
its point of origin under your data-sovereignty policy.

**Federated training** (training locally at each data's point of origin,
sharing only model updates rather than raw data with an aggregation
point) is the fallback when data must not leave its origin — whether for
regulatory reasons, policy, or because raw data is more sensitive than a
derived model update. This is a substantial complexity increase, not a
drop-in substitute: it requires an aggregation service, a secure transport
for updates, and tolerance for clients that are offline or slow when a
training round runs — do not adopt it unless centralized training is
genuinely unavailable to you.

## Decision: bounding leakage from shared model updates

Even a federated model *update* (rather than raw data) can leak
information about the data it was computed from — a large or unusual
update can reveal something about an unusual training example. If this
risk matters for your data (e.g. training examples could be individually
identifying), a noise-injection mechanism applied to updates before
aggregation (broadly, a differential-privacy approach) bounds how much any
single update can reveal, at a cost: added noise degrades model utility,
and the amount of noise needed to reach a meaningful privacy guarantee is
not obvious from first principles.

- Treat the noise-vs-utility trade-off as a decision to make and document
  explicitly for your own data and threat model — not a default value
  taken from a library or another project's configuration. What counts as
  "enough" privacy budget depends on how sensitive your specific training
  examples are and what would happen if one were reconstructed.
- If this mechanism is not applied, document explicitly that model updates
  are treated as sensitive as the raw data they're derived from, and
  protect their transport and storage accordingly rather than leaving that
  gap implicit.

## Decision: data minimization before training

Independent of centralized-vs-federated and independent of noise
injection, strip, hash, or generalize identifying fields in training data
*before* it reaches the training pipeline, rather than relying solely on
downstream protections. A field removed at ingest can't leak later,
regardless of what training or logging mistakes happen downstream.

## Decision: retention and deletion scope

If training data derives from identifiable people or specific
environments, define a retention window and deletion path for that raw
data, independent of the model artifact's own retention. Be explicit about
a real limitation: a trained model does not "contain" its training data in
a form that can be selectively deleted the way a database row can — if a
deletion request applies to something already folded into a model's
weights, document that this may require retraining rather than promising
a deletion you cannot mechanically deliver. Retention/deletion policy for
raw training data and for trained model artifacts should therefore be
tracked and reasoned about separately.

## Illustrative snippet

```python
# Illustrative only — conceptual sketch, not a deployable training loop.
# Adapt noise scale and aggregation approach to your own privacy analysis;
# do not treat the numbers below as a real recommendation.

def clip_and_noise(update, clip_norm: float, noise_multiplier: float):
    """Bound one client's contribution, then add calibrated noise
    before the update is sent to aggregation — not after."""
    clipped = clip_by_norm(update, clip_norm)
    noise = sample_gaussian_noise(scale=noise_multiplier * clip_norm)
    return clipped + noise
```

## Adapt this to your setup — checklist

- [ ] Confirmed whether centralized training is actually disallowed by
      your data-sovereignty policy before adopting federated training's
      added complexity.
- [ ] If updates could individually leak sensitive information, chosen and
      documented a specific noise/utility trade-off — not a default.
- [ ] Identifying fields are stripped/hashed/generalized at ingest, not
      only downstream.
- [ ] Retention and deletion policy for raw training data is tracked
      separately from retention policy for trained model artifacts, and
      the limits of model "deletion" are documented rather than implied.
