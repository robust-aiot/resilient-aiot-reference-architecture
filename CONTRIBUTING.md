# Contributing

This is a research reference artifact. Contributions that improve its value
as a *generic* reference are welcome; contributions that narrow it toward
one specific product, vendor, or deployment are generally out of scope.

## Ground rules

- **Genericity over specificity.** Describe decisions and trade-offs, not a
  single implementation. Where something depends on hardware or vendor
  choices, phrase it conditionally ("if X, do A; if Y, do B") instead of a
  hard-coded default.
- **No real infrastructure identifiers.** No real IP addresses, hostnames,
  domains, MAC addresses, or serial numbers. Use only self-evidently generic
  examples (RFC 1918 / RFC 5737 address ranges, `example.local`, etc.).
- **No real secrets or credentials**, ever, including in examples or commit
  history.
- **No personal or institutional names or affiliations** in file content
  (README, docs, code comments, commit messages). Attribution fields should
  remain explicit placeholders (e.g. `<YOUR NAME / INSTITUTION>`).
- **Snippets are illustrative, not deployable.** Keep code/config examples
  short and clearly labeled as something to adapt, not a manifest to apply
  as-is.

## Style

- Markdown for prose; keep lines reasonably short and prefer headings over
  deep nesting.
- Prefer linking between documents (e.g. from `ARCHITECTURE.md` to the
  `docs/` playbook that justifies a decision) over duplicating rationale in
  multiple places.
