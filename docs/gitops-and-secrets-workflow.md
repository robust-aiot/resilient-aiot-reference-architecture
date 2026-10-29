# GitOps and Secrets Workflow

## Purpose / scope

Running several archetype-scoped clusters (see
[`../ARCHITECTURE.md`](../ARCHITECTURE.md)) means the same two problems —
"how does declared configuration reach each cluster" and "how do secrets
reach each cluster without living in plaintext in Git" — need a consistent
answer across all of them. This document covers that pair of decisions.

## Decision: GitOps reconciliation model

A GitOps reconciler running inside each cluster, continuously reconciling
that cluster's state against a Git repository, is a common default for
edge/AIoT platforms because it gives you: an audit trail of every declared
change (the commit log — directly relevant to resilience criteria around
auditability), a recovery path after a cluster is rebuilt (point the
controller at the same repo path and it reconstructs state), and no need
for an operator to have direct cluster access for routine config changes.

**Decision: one repo per cluster vs. one repo for the whole platform.**
- One repo per cluster keeps each cluster's blast radius contained (a bad
  commit to one cluster's repo can't affect another) and keeps access
  control simple if different clusters warrant different contributor
  access.
- One repo for the whole platform, with per-cluster paths, reduces the
  number of repos to maintain and makes cross-cluster changes (e.g. a
  shared base configuration) a single commit instead of several
  coordinated ones.
- Either is reasonable; what matters is being consistent, and documenting
  which reconciler watches which path so "why didn't my change apply"
  always has the same first debugging step (confirm the right kustomization
  points at the right path).

**Decision: reconciliation order for interdependent resources.** If your
GitOps tooling supports explicit source-then-config reconciliation (first
confirm the Git source itself is up to date, then reconcile the
configuration that depends on it), prefer triggering reconciliation in
that explicit order during manual intervention — reconciling a downstream
resource against a stale cached source produces confusing "my change isn't
applying" symptoms that look like a bug but are actually a caching issue.

## Decision: secrets encryption approach

Covered in more depth per-archetype in
[`edge-ai-node-cluster.md` §2](edge-ai-node-cluster.md#2-secrets-management-setup);
the platform-wide addition here is **key scoping across clusters**.

- **One encryption key per cluster, not one shared platform-wide key.** A
  shared key means a single leak (a compromised node, a mishandled backup)
  decrypts every secret on every cluster. A per-cluster key confines a
  leak to that cluster's secrets.
- **Back up every cluster's key outside that cluster**, and outside any
  other cluster whose loss would be correlated with it (e.g. don't back up
  a cluster's key only inside another cluster on the same power circuit).
  A password manager, a hardware token, or an offline copy are all
  reasonable targets — the requirement is independence from the platform's
  own infrastructure, not a specific tool.
- **Decrypt at reconciliation time, not at rest anywhere else.** Secrets
  should exist unencrypted only inside the cluster they're decrypted for,
  for as short a time/scope as the orchestrator allows.

## Decision: internal registry and internal Git host credentials

If the platform runs its own container registry and/or Git host (commonly
on the observability archetype — see
[`edge-observability-cluster.md` §4](edge-observability-cluster.md#4-core-software-role)),
every other cluster needs credentials to pull from them. Two sub-decisions:

- **Registry pull credentials:** scope a distinct pull credential per
  consuming cluster/namespace where practical, rather than one shared
  credential embedded in every node's registry-mirror configuration —
  narrower scope means a compromised node leaks less.
- **Bootstrap credential for the GitOps reconciler itself:** the very
  first credential a newly-provisioned cluster needs (to reach the shared
  Git host and start reconciling) has to be provisioned imperatively,
  before GitOps exists to manage it. Document this bootstrap step
  explicitly as a manual, one-time action per new cluster — it's the one
  credential that can't be rotated via the same GitOps loop it enables.

## Illustrative snippet

```yaml
# Illustrative only — adapt path patterns, key identifiers, and tool
# choice to your own setup. Not a deployable configuration.
# One key-scoping rule per cluster's secrets path; each cluster in the
# platform gets its own rule block with its own key.
creation_rules:
  - path_regex: clusters/cluster-a/.*\.yaml$
    encrypted_regex: ^(data|stringData)$
    age: age1clusteraexamplekeyplaceholder00000000000000000000000000
  - path_regex: clusters/cluster-b/.*\.yaml$
    encrypted_regex: ^(data|stringData)$
    age: age1clusterbexamplekeyplaceholder00000000000000000000000000
```

## Adapt this to your setup — checklist

- [ ] Decided one-repo-per-cluster vs. one-repo-for-the-platform, and
      documented which reconciler watches which path.
- [ ] One encryption key per cluster; each backed up outside the platform.
- [ ] Registry pull credentials scoped per consumer where practical.
- [ ] Bootstrap credential for each new cluster's GitOps reconciler
      documented as an explicit manual step.
- [ ] Reconciliation-order guidance (source before dependent config)
      documented for whoever debugs "my change didn't apply."
