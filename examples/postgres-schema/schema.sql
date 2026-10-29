-- Illustrative example only — adapt to your setup, not a deployable manifest.
--
-- Sketches one way to hold time-series, graph, vector, and geospatial data
-- side by side in a single Postgres-family database. Extension names shown
-- are examples: if your distribution ships a different time-series, graph,
-- or vector extension (or none), substitute accordingly, or fall back to
-- plain relational tables where a dedicated extension isn't available.

-- Extensions are optional and environment-dependent; enable only what you
-- actually have available and licensed to use.
-- CREATE EXTENSION IF NOT EXISTS vector;       -- e.g. pgvector, for embeddings
-- CREATE EXTENSION IF NOT EXISTS postgis;      -- for geospatial types
-- (a time-series extension, if used, typically converts a table into a
--  hypertable/chunked table after creation rather than via a plain
--  CREATE TABLE — consult your extension's own setup docs)

-- 1) Time-series: sensor readings.
-- If using a time-series extension, this table would typically be
-- registered as a hypertable (or equivalent) partitioned on `observed_at`
-- after creation.
CREATE TABLE sensor_reading (
    device_id   TEXT NOT NULL,           -- opaque device identifier, not a real serial number
    observed_at TIMESTAMPTZ NOT NULL,
    metric      TEXT NOT NULL,           -- e.g. 'temperature_c', adapt to your taxonomy
    value       DOUBLE PRECISION NOT NULL,
    PRIMARY KEY (device_id, observed_at, metric)
);

-- 2) Graph: entities and relationships, modeled with plain relational
-- tables here so the example works with or without a graph extension. If
-- your Postgres distribution ships a native graph extension, prefer its
-- node/edge primitives instead of this table pair.
CREATE TABLE graph_node (
    node_id    UUID PRIMARY KEY,
    node_type  TEXT NOT NULL,            -- e.g. 'device', 'site', 'model'
    attributes JSONB NOT NULL DEFAULT '{}'
);

CREATE TABLE graph_edge (
    source_id   UUID NOT NULL REFERENCES graph_node(node_id),
    target_id   UUID NOT NULL REFERENCES graph_node(node_id),
    edge_type   TEXT NOT NULL,           -- e.g. 'located_at', 'derived_from'
    attributes  JSONB NOT NULL DEFAULT '{}',
    PRIMARY KEY (source_id, target_id, edge_type)
);

-- 3) Vector: embeddings for similarity search (e.g. over inference logs or
-- retrieved documents). `vector(N)` requires a vector-similarity extension;
-- pick a dimension matching your embedding model.
CREATE TABLE embedding (
    item_id    UUID PRIMARY KEY REFERENCES graph_node(node_id),
    -- embedding vector(768),           -- uncomment once a vector extension is enabled
    model_name TEXT NOT NULL             -- e.g. '<EMBEDDING MODEL NAME, TBD>'
);

-- 4) Geospatial: physical placement of devices/sites.
CREATE TABLE site_location (
    site_id  UUID PRIMARY KEY REFERENCES graph_node(node_id)
    -- , geom geometry(Point, 4326)      -- uncomment once PostGIS is enabled
);
