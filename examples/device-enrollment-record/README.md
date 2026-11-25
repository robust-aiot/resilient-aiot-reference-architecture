# Example: device enrollment record

**Illustrative example, adapt to your setup — not a deployable component.**

`enrollment-record.json` sketches the minimum an enrollment record needs
to hold per the decisions in
[`../../docs/device-enrollment-and-decommissioning-workflow.md`](../../docs/device-enrollment-and-decommissioning-workflow.md#decision-what-enrollment-establishes):
an identity, a reference to the credential backing it (never the
credential's own secret material — that belongs in your secret store, per
[`../../docs/gitops-and-secrets-workflow.md`](../../docs/gitops-and-secrets-workflow.md)),
and a status that reflects the decommissioning cases that document
describes (`active`, `revoked-planned`, `revoked-lost-stolen`,
`revoked-replaced`).

This is a record shape to adapt, not a schema to apply as-is — field names
and the status enum should match your own identity scheme and
decommissioning process.
