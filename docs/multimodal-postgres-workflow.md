# Multimodal Postgres Workflow

## Purpose / scope

AIoT platforms commonly need to store several structurally different kinds
of data — sensor time-series, entity/relationship graphs, vector
embeddings for similarity search, and geospatial data — and correlating
across those kinds is often more valuable than any one in isolation (e.g.
"what other sensors near this one, graph-wise, saw an anomaly at a similar
embedding distance, in the same time window, within N meters?"). This
document covers the decision of consolidating those data shapes into one
Postgres-family database via extensions, versus running separate
purpose-built databases.

## Decision: one extended database vs. several specialized databases

**Consolidate into one Postgres instance (with extensions) when:**
- Cross-modal queries (joining time-series, graph, vector, and/or
  geospatial data in a single query) are a core, frequent access pattern
  rather than a rare exception.
- Operational simplicity (one database to back up, secure, and monitor)
  matters more than each modality having a best-in-class dedicated engine.
- The data volume per modality is within what a well-tuned Postgres
  extension can handle — extensions are usually good, not always optimal,
  at each individual modality compared to a dedicated engine at very large
  scale.

**Prefer separate, specialized databases when:**
- Any one modality's scale or query pattern genuinely needs a
  purpose-built engine (e.g. a dedicated vector database with
  approximate-nearest-neighbor indexes tuned far beyond what a Postgres
  extension offers, at a scale where that difference matters).
- Different modalities have very different availability/backup
  requirements that a single instance would force into lockstep.

This reference architecture uses the consolidated approach as its running
example because cross-modal correlation is a first-class goal here — adapt
this decision to your own access patterns.

**Trade-offs of the consolidated approach:** one connection pool, one
backup/DR story, one set of access controls to reason about, and
cross-modal joins are ordinary SQL joins — against the instance now
carrying multiple extensions' worth of operational quirks (index
maintenance, extension-specific upgrade steps) instead of one engine's,
where upgrading the base database version requires checking every
extension's compatibility, not just one engine's release notes. A single
instance is also a single blast radius for this data — mitigate with the
backup approach in
[`edge-inference-cluster.md` §4](edge-inference-cluster.md#4-core-software-role)
(application-level *and* database-native continuous backup, both local and
cross-cluster).

## Decision: extension choice per modality

- **Time-series** — a hypertable-style extension that partitions large,
  append-heavy tables transparently while keeping standard SQL semantics,
  if your time-series volume is large enough that plain table partitioning
  becomes unwieldy. If volume is modest, plain partitioned tables may be
  sufficient without adding an extension at all.
- **Graph** — a property-graph extension that lets you run graph-traversal
  queries (e.g. a Cypher-like query language) over data that still lives
  in ordinary relational tables underneath, if you need entity/relationship
  traversal (e.g. "what detections are within two hops of this sensor").
  If your relationships are simple and shallow, a conventional foreign-key
  schema with recursive CTEs may be sufficient instead.
- **Vector similarity** — a vector-column-and-index extension for
  embedding storage and approximate nearest-neighbor search, if embeddings
  are generated as part of your pipeline (e.g. for semantic search over
  detections or documents) and need to be queried alongside relational
  data in the same transaction.
- **Geospatial** — a spatial-types-and-indexing extension if any data
  carries meaningful location semantics (point-in-radius queries,
  geocoding joins) beyond a plain lat/lon pair compared with arithmetic.

## Illustrative snippet

```sql
-- Illustrative only — adapt table/column names, extension choices, and
-- types to your own schema. Not a deployable migration.

-- time-series: a hypertable-style table for sensor readings
CREATE TABLE sensor_readings (
    sensor_id   text        NOT NULL,
    observed_at timestamptz NOT NULL,
    metric      text        NOT NULL,
    value       double precision
);
-- SELECT create_hypertable('sensor_readings', 'observed_at');  -- if using a TS extension

-- vector: an embedding column alongside relational columns
ALTER TABLE detections ADD COLUMN embedding vector(768);  -- if using a vector extension

-- geospatial: a location column with a spatial index
ALTER TABLE sensor_locations ADD COLUMN geom geometry(Point, 4326);
-- CREATE INDEX ON sensor_locations USING GIST (geom);
```

## Adapt this to your setup — checklist

- [ ] Confirmed cross-modal queries are frequent enough to justify
      consolidation, not just theoretically possible.
- [ ] Chosen extensions per modality based on actual query needs, not
      "install everything available."
- [ ] Verified upgrade compatibility across all installed extensions
      before planning a base-version upgrade.
- [ ] Backup strategy covers both application-level and database-native
      continuous backup (see
      [`edge-inference-cluster.md`](edge-inference-cluster.md)).
