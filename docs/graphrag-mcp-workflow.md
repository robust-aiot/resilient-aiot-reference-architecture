# GraphRAG-over-MCP Workflow

## Purpose / scope

Once sensor/detection data lives in a graph (see
[`multimodal-postgres-workflow.md`](multimodal-postgres-workflow.md)), a
natural next step is letting an LLM agent query it — a GraphRAG pattern
(retrieval grounded in graph traversal, rather than plain vector search
alone) exposed to agents as MCP (Model Context Protocol) tools. This
document covers the decisions in designing that tool surface, not a
specific server implementation.

## Decision: tool granularity

**Narrow, purpose-built tools** (e.g. "list sensors," "get recent readings
for a sensor," "search detections by description") are easier for a model
to call correctly, easier to authorize individually, and produce
predictable output shapes — at the cost of needing to anticipate the
query patterns you expose in advance.

**A small number of general-purpose tools** (e.g. "run an arbitrary graph
query," "answer this question against the graph") cover query patterns you
didn't anticipate, at the cost of being harder for the model to use
correctly and much harder to authorize safely (see next decision).

A reasonable default: offer several narrow tools covering your known,
common access patterns, plus **at most one** general-purpose escape hatch
for the long tail — rather than only the general-purpose tool, or a very
large number of narrow tools that starts to resemble a full query
language anyway.

## Decision: exposing raw query execution

A tool that runs an arbitrary graph query (e.g. raw Cypher) supplied by
the model is powerful and covers cases no narrow tool anticipated — but it
is effectively a SQL-injection-shaped risk surface, since the model's tool
input becomes a query executed against your data.

- If you expose this at all, make the query engine's connection
  **read-only** at the database-role level (not just "the tool doesn't
  issue writes" in application code) — application-level restrictions are
  bypassable if the model is adversarially prompted or simply makes a
  mistake; a database-level read-only role is not.
- Consider a query timeout and a result-row cap enforced server-side,
  independent of anything the query itself requests, so a broad or
  accidentally expensive query can't degrade the whole database for other
  consumers.
- Log the literal query executed for each call to this tool distinctly
  from your other tool-call logs — this is the tool most worth being able
  to audit after the fact.

## Decision: natural-language-to-query translation

Offering a tool that takes a natural-language question and internally
translates it to a graph query (rather than requiring the calling agent to
write the query itself) can improve reliability for common questions, at
the cost of an extra translation step that can itself introduce errors.
If you build this, treat the translation step as untrusted input to the
query engine the same way you would treat model-supplied raw query text —
the read-only-role and timeout/cap mitigations above still apply.

## Decision: authentication

An MCP server exposing query access to your data (even "read-only" data)
is a sensitive endpoint once it's reachable on the network — the whole
point is that an agent can extract information from it efficiently, which
is exactly what makes it worth guarding. Require bearer-token (or
equivalent) authentication from the point the endpoint is first exposed on
the network, not as a hardening step added later.

## Illustrative snippet

```python
# Illustrative only — adapt names, parameters, and the underlying query
# to your own graph schema and tool framework. Not a deployable server.

@mcp.tool()
async def get_entity_events(entity_id: str, limit: int = 20) -> str:
    """Return recent events associated with a graph entity.

    Narrow, purpose-built tool: fixed query shape, bounded result size,
    parameterized input (no raw query text accepted from the caller).
    """
    rows = await run_bounded_query(
        "MATCH (e:Entity {id: $id})-[:PRODUCED]->(ev:Event) "
        "RETURN ev ORDER BY ev.observed_at DESC LIMIT $limit",
        {"id": entity_id, "limit": min(limit, 100)},
    )
    return format_events(rows)

@mcp.tool()
async def run_query(query: str) -> str:
    """Escape hatch: run an arbitrary read-only graph query.

    Requires: DB connection scoped to a read-only role, server-side
    timeout and row cap, and its own distinct audit log — see the
    'exposing raw query execution' discussion above.
    """
    ...
```

## Adapt this to your setup — checklist

- [ ] Covered known, common query patterns with narrow tools before
      reaching for a general-purpose escape hatch.
- [ ] If a raw-query tool is exposed, its DB connection is
      database-role-level read-only, not just application-level.
- [ ] Server-side timeout and result-row cap enforced independent of the
      query's own request.
- [ ] Raw-query calls are logged separately and are the first thing
      checked during an audit.
- [ ] Authentication is required from first exposure, not added later.
