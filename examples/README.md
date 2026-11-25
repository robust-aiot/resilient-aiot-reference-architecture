# Examples

Short, illustrative configuration/code snippets referenced from the docs
in [`../docs/`](../docs/). Each lives in its own subdirectory with a short
README stating what it illustrates.

## Contents

- [`postgres-schema/`](postgres-schema/) — a placeholder schema combining
  time-series, graph, vector, and geospatial tables/types in one database.
- [`sensor-bridge/`](sensor-bridge/) — a minimal, config-driven
  subscribe → transform → publish pub/sub bridge pattern.
- [`graphrag-mcp-tooldefs/`](graphrag-mcp-tooldefs/) — generic MCP tool
  definitions exposing graph query/traverse operations.
- [`network-policy-default-deny/`](network-policy-default-deny/) —
  default-deny network policy with one explicit allow rule layered on top.
- [`device-enrollment-record/`](device-enrollment-record/) — a minimal
  device enrollment/identity record shape, including revocation status.
- [`time-sync-config/`](time-sync-config/) — an internal-first time-sync
  configuration with external fallback.

## Ground rules for anything added here

- Each snippet must be clearly labeled ("illustrative example, adapt to
  your setup — not a deployable component") and say what decision or doc
  section it illustrates.
- Snippets are illustrative fragments to adapt, **not** a deployable
  manifest set — do not add a snippet that only makes sense as part of a
  complete, applyable configuration.
- No real IPs, hostnames, domains, MAC addresses, or serial numbers — use
  only self-evidently generic examples (RFC 1918 / RFC 5737 ranges,
  `example.local`, etc.).
- No real secrets or credentials.
