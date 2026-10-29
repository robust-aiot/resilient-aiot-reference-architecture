# Example: multimodal Postgres schema

**Illustrative example, adapt to your setup — not a deployable component.**

`schema.sql` sketches how time-series, graph, vector, and geospatial data
can live in a single Postgres-family database rather than four separate
stores, illustrating the decisions discussed in
[`../../docs/multimodal-postgres-workflow.md`](../../docs/multimodal-postgres-workflow.md).

It is intentionally minimal: a handful of placeholder tables/types per
modality, not a real domain schema. Extension names are given as examples
(pgvector, PostGIS, a time-series extension, a graph-oriented extension or
plain relational tables used graph-style) — pick the ones that match your
Postgres distribution and licensing constraints; not all are available or
appropriate everywhere.
