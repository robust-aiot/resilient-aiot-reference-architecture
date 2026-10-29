# Architecture

## Purpose and scope

This document describes the reasoning behind running several small
clusters, each at a different point in its hardware lifecycle, as a
research pattern for building a resilient AIoT platform — rather than
one large, uniform cluster. It names three archetypes and how they
typically relate; the per-archetype playbooks in [`docs/`](docs/) go into
implementation-level decisions and trade-offs for each.

Archetype names below are generic (Archetype A/B/C) on purpose: what
matters for reuse is the role each plays and the constraints that shape
it, not any specific hardware or cluster name.

## Why several small clusters instead of one

Edge AI hardware has a much shorter and more variable lifecycle than
typical server hardware — accelerator boards get swapped, prototypes get
rebuilt from scratch, and failure modes differ by node class (a
prototyping node failing is routine; an observability node failing is not).
Splitting the platform into archetype-scoped clusters buys:

- **Blast-radius isolation.** An unstable experiment can't take down the
  monitoring, logging, or GitOps plane it's observed by.
- **Independent lifecycle management.** Each archetype can be rebuilt,
  upgraded, or replaced on its own schedule without coordinating a
  platform-wide maintenance window.
- **Resource shape matched to role.** Low-power, high-uptime nodes for
  observability; disposable, frequently-rebuilt nodes for experimentation;
  larger or heterogeneous nodes for inference — instead of one node
  profile compromised to fit every role.

The cost of this approach is more operational surface area than a single
cluster (see [Trade-offs](#trade-offs-of-this-multi-cluster-approach)
below).

## Archetypes

### Archetype A — Edge AI Node (early-stage experimentation)

- **Purpose:** prototyping AI/ML workloads on constrained, often
  accelerator-equipped edge hardware, before design decisions are stable
  enough to productionize.
- **Typical shape:** one node or a small number of nodes; frequently
  rebuilt; expected to be unstable.
- **Role in the resilience story:** a deliberate "fail-fast" sandbox.
  Instability here is acceptable *as long as it is contained* — it must
  not propagate to the other archetypes (see
  [`CRITERIA_MAPPING.md`](CRITERIA_MAPPING.md) for how this containment
  maps to the evaluation framework used in the accompanying articles).

### Archetype B — Edge Observability (lightweight support)

- **Purpose:** platform-wide monitoring, logging, alerting, and the light
  support services (GitOps reconciliation, secrets distribution) that the
  other archetypes depend on.
- **Typical shape:** a small number of low-power, high-uptime nodes with
  minimal churn.
- **Role:** the platform's nervous system. If this archetype degrades, the
  operator loses visibility into every other archetype — so it is held to
  a materially higher availability bar than Archetype A, even though it
  typically runs on less powerful hardware.

### Archetype C — Edge Inference (mature multi-node)

- **Purpose:** production-like, multi-node AI inference serving, for
  workloads that have graduated out of Archetype A.
- **Typical shape:** multiple nodes, potentially heterogeneous (mixed
  accelerator types across nodes), with more operational maturity: health
  checks, rolling updates, and redundancy across nodes.
- **Role:** where resilience mechanisms — state consistency, recoverability,
  operational continuity under partial failure — are exercised under
  closer-to-production conditions.

## How the archetypes typically communicate

- **Event bus / pub-sub** (e.g. MQTT, NATS — pick based on message-size
  and delivery-guarantee needs) carries sensor and inference event traffic
  between archetypes. This decouples producers from consumers so a slow or
  down consumer does not block a producer upstream.
- **Shared object storage** (e.g. an S3-compatible store) holds model
  artifacts, datasets, and logs that need to be available to more than one
  archetype without a direct network dependency between their control
  planes.
- Direct, synchronous dependencies *between* archetype control planes are
  deliberately avoided. Archetype B is the one nearly everything else has
  a dependency on, and only in the pull direction (scraping metrics,
  shipping logs, reconciling declared config) — not the reverse.

```mermaid
flowchart LR
    subgraph A["Archetype A — Edge AI Node<br/>(early-stage experimentation)"]
        A1["Edge node(s)"]
    end
    subgraph C["Archetype C — Edge Inference<br/>(mature multi-node)"]
        C1["Inference node"]
        C2["Inference node"]
        C3["Inference node"]
    end
    subgraph B["Archetype B — Edge Observability<br/>(lightweight support)"]
        B1["Metrics / logs / alerting"]
        B2["GitOps + secrets controller"]
    end
    subgraph Shared["Shared infrastructure"]
        EB[["Event bus (pub/sub)"]]
        OS[("Object storage")]
    end

    A1 -- publishes events --> EB
    C1 -- publishes events --> EB
    C2 -- publishes events --> EB
    EB -- subscribes --> C3

    A1 -- artifacts --> OS
    C1 -- artifacts --> OS
    OS -- artifacts --> C2
    OS -- artifacts --> C3

    A1 -. scraped by .-> B1
    C1 -. scraped by .-> B1
    C2 -. scraped by .-> B1
    C3 -. scraped by .-> B1
    B2 -. reconciles config of .-> A1
    B2 -. reconciles config of .-> C1
```

## Trade-offs of this multi-cluster approach

| Consideration | This pattern (N archetype-scoped clusters) | Single cluster |
|---|---|---|
| Blast radius | Contained per archetype | One failure can affect every workload |
| Lifecycle management | Independent per archetype | Coordinated platform-wide |
| Resource shape | Matched per role | Compromise profile for all roles |
| Operational overhead | Higher (N clusters to patch/upgrade/secure) | Lower |
| Cross-cluster coordination | Required for config/secrets propagation (see [`docs/gitops-and-secrets-workflow.md`](docs/gitops-and-secrets-workflow.md)) and for the shared event bus / object storage | Not needed |

A single cluster may be preferable at small scale, where the operational
overhead of running several clusters outweighs the isolation benefit, or
where all workloads genuinely share the same lifecycle and trust boundary
— in which case namespace- and network-policy-level isolation within one
cluster can approximate some of the same containment at lower operational
cost.

## See also

- [`docs/`](docs/) — per-archetype playbooks and shared-pattern workflows
  that implement the decisions summarized here.
- [`CRITERIA_MAPPING.md`](CRITERIA_MAPPING.md) — how the components and
  decisions documented in this repository map to the resilience (R1–R5)
  and trustworthiness (T1–T6) evaluation criteria used in the accompanying
  articles.
