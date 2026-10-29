# Resilient AIoT Reference Architecture

## What this is

This repository is the public, citable **reference-architecture artifact**
for a research platform built around resilient and trustworthy AI + IoT
(AIoT) systems: edge/gateway/cloud stacks for AI-assisted sensing and
control that keep operating, in a degraded but well-defined way, under
conditions such as network partition, constrained compute/power, or a
compromised node.

It is written as a **generic workflow/reference** for other researchers and
practitioners to design their *own* equivalent system — not a sanitized
copy of any single private deployment, and not a deployable product. Where
a decision depends on hardware or vendor specifics, this repository states
it as a condition ("if X, do A; if Y, do B") rather than a hard-coded
default. Code/config snippets throughout are short and illustrative, not a
deployable manifest set.

## Relationship to the dissertation and articles

This artifact accompanies a doctoral dissertation and its associated
articles on resilient and trustworthy AIoT systems. The dissertation and
articles define and evaluate the resilience/trustworthiness criteria this
architecture is designed against; this repository documents the
architectural patterns and trade-offs themselves so they can be reused
independently of that publication.

`<CITATION: anchor article or kappa, TBD — update once available>`

A companion repository, `resilient-aiot-synthetic-benchmarks`, holds
synthetic benchmarks that quantify some of the trade-offs discussed here.
`<LINK: resilient-aiot-synthetic-benchmarks repository, TBD — update once published>`

## Repository layout

- [`docs/`](docs/) — architectural playbooks and shared-pattern workflows.
  See [`docs/README.md`](docs/README.md) for the current index.
- [`examples/`](examples/) — short, illustrative configuration/code
  snippets referenced from the docs. Not a deployable system; adapt before
  use.
- [`ARCHITECTURE.md`](ARCHITECTURE.md) — the overall reference architecture:
  the reasoning for the archetypes it's organized around and how they
  typically relate to one another.
- [`CRITERIA_MAPPING.md`](CRITERIA_MAPPING.md) — maps the decisions and
  components documented here to the evaluation-framework criteria IDs used
  in the accompanying articles.

## How to cite this repository

If you use this work, please cite it using the metadata in
[`CITATION.cff`](CITATION.cff), or the anchor publication once available:

`<CITATION: anchor article or kappa, TBD — update once available>`

## License

Apache License, Version 2.0 — see [`LICENSE`](LICENSE). Update the
copyright holder placeholder before publishing.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md).
