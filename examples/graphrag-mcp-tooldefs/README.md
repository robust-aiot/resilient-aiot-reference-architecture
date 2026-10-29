# Example: GraphRAG tool definitions over MCP

**Illustrative example, adapt to your setup — not a deployable component.**

`tools.json` sketches how a graph-backed retrieval store (see
[`../postgres-schema/`](../postgres-schema/) for one example schema it
could sit on top of) can be exposed to an agent as a small set of MCP
(Model Context Protocol) tools, as discussed in
[`../../docs/graphrag-mcp-workflow.md`](../../docs/graphrag-mcp-workflow.md).

Two tools are defined: `graph_query` (look up nodes matching a filter) and
`graph_traverse` (walk edges outward from a starting node, bounded by
depth). Node/edge type names and the model name are placeholders — replace
them with your own graph schema and the model you're actually integrating
with.
