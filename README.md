# Resilient AIoT Reference Architecture

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23774812.svg)](https://doi.org/10.5281/zenodo.23774812)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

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

This repository supports the following article(s):

- The four articles of the dissertation "Resilient and Trustworthy AIoT Systems" (arXiv preprints; identifiers will be added here once posted).

Release `v1.0.0` accompanies these articles. It is a generalised companion
and was not used to produce their reported measurements.

A companion repository, `resilient-aiot-synthetic-benchmarks`, holds
synthetic benchmarks that quantify some of the trade-offs discussed here.
Archived release: [doi:10.5281/zenodo.23776815](https://doi.org/10.5281/zenodo.23776815).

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

Please cite the archived release, not the repository URL:

> A. Klemetti, "resilient-aiot-reference-architecture," v1.0.0, Zenodo, 2026.
> doi:10.5281/zenodo.23774812

GitHub's "Cite this repository" button reads [`CITATION.cff`](CITATION.cff).

## Using the examples

The playbooks in `docs/` need no tooling. The one runnable example,
`examples/sensor-bridge/bridge.py`, is illustrative; it uses Python's
standard library plus PyYAML (`pip install pyyaml`) and Python 3.10 or
newer (it uses `str | None` annotations).

Tested with: TODO (exact Python and PyYAML versions).

## License

Copyright 2026 Aarne Klemetti (see [`NOTICE`](NOTICE)).

- Code (including `examples/`): Apache-2.0, see [`LICENSE`](LICENSE).
- Data and documentation (including `docs/`): CC BY 4.0, see
  [`LICENSE-DATA`](LICENSE-DATA).

## Author and contact

- Aarne Klemetti, ORCID [0000-0001-7806-6585](https://orcid.org/0000-0001-7806-6585)
- Contact: TODO (permanent, non-institutional email)

## Acknowledgements and AI assistance

Parts of this repository (code, tests and documentation) were developed with
the assistance of Claude (Anthropic), including Claude Code, used as a coding
and writing assistant (model versions: TODO). The author reviewed, tested and
edited all AI-assisted output and is solely responsible for the content,
correctness and licensing of this repository. Claude is not an author.

Thanks to TODO for review feedback.

## Changelog

See [`CHANGELOG.md`](CHANGELOG.md).

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md).
