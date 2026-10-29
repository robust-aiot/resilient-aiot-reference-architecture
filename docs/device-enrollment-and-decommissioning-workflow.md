# Device Enrollment and Decommissioning Workflow

## Purpose / scope

[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md#decision-devicesensor-identity)
mentions "a provisioned identifier assigned at enrollment time" as one
device-identity option, without describing what enrollment actually
establishes or how it's later revoked. This document covers bringing a
sensor/end-device into the platform's trust boundary, and formally
removing one — distinct from the node-level cluster provisioning in
[`edge-inference-cluster.md`](edge-inference-cluster.md#1-hardware--os-decisions),
since a sensor or end-device typically doesn't run this platform's own
OS/GitOps stack at all and sits on a different trust boundary entirely.

If every device your platform ingests from is integrated via a vendor's
own cloud/identity system (see the vendor-cloud-integrated path in
[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md#decision-tokencredential-rotation-for-cloud-integrated-sensors)),
this document's enrollment decisions apply to that vendor relationship
rather than to individual devices — you're not the one issuing per-device
credentials in that case.

## Decision: what enrollment establishes

At minimum, enrollment should establish two things together, not just an
identifier on its own: a unique identity (per the identity-scheme decision
already made in
[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md#decision-devicesensor-identity))
and a credential that device will use to authenticate the data it
publishes under that identity. An identifier with nothing backing it is
just a label anyone could claim — the credential is what makes the
identity claim actually trustworthy (see
[`CRITERIA_MAPPING.md`](../CRITERIA_MAPPING.md) for how this ties to the
evaluation framework used in the accompanying articles).

- A constrained microcontroller-class device may only support a
  lightweight pre-shared key.
- A more capable gateway-class device can support certificate-based mutual
  TLS, which additionally lets you revoke a specific device without
  invalidating others' keys derived from a shared secret.

Choose per device class based on what it can actually support, not
uniformly across the whole fleet.

## Decision: enrollment trust anchor

Establishing that a device claiming a given identity actually *is* that
device is a separate question from generating the credential:

- **Physical/local enrollment** — a technician with local access
  provisions the credential directly onto the device (e.g. over a wired
  connection, not the network it will later publish over). Requires no
  network-based trust at all, at the cost of needing physical access per
  device, which doesn't scale to a large or geographically distributed
  fleet.
- **Remote/zero-touch enrollment** — a device ships with a
  manufacturer-embedded credential you can verify against a known
  manufacturer root, and self-enrolls over the network on first boot.
  Scales to large fleets without physical access, at the cost of trusting
  the manufacturer's provisioning process and supply chain as the actual
  root of trust.

Pick based on fleet size and whether physical access to each device is
practical — physical enrollment for a small, locally-deployed fleet;
zero-touch for a large or remote one.

## Decision: credential continuity across hardware replacement

If a device is physically replaced (hardware failure, upgrade) but should
keep the same logical identity in the ingest path, explicitly revoke the
old credential as part of the swap — don't leave it valid simply because
no one thought to revoke it. A still-valid credential for hardware that no
longer exists is a dangling trust relationship with no legitimate holder,
which is exactly the kind of gap a compromise would exploit.

## Decision: decommissioning

Three distinct cases, each needing its own defined action rather than one
generic "remove the device" step:

- **Planned retirement.** Revoke the credential. If the device cached any
  raw personal or sensitive data locally (see
  [`privacy-preserving-training-workflow.md`](privacy-preserving-training-workflow.md)),
  decide whether it needs to be wiped before final power-down, and
  document that decision rather than leaving it to whoever happens to
  physically decommission the hardware.
- **Lost or stolen.** Revoke immediately, and treat the device the same
  way [`compromised-node-containment-workflow.md`](compromised-node-containment-workflow.md#decision-credential-rotation-scope-after-a-suspected-compromise)
  treats a compromised cluster node: rotate anything that credential could
  have been used to access, not only the credential itself, since a
  physically-possessed device may have other embedded secrets beyond its
  enrollment credential.
- **Failed and replaced.** Revoke the old credential when the replacement
  is enrolled — see the previous section; this is the routine case, not an
  incident, but still requires an explicit action rather than being
  assumed to happen automatically.

## Decision: whether revocation is actually enforced

A credential that is cryptographically valid but *should* have been
revoked is only actually blocked if something in the ingest path checks
revocation status, not merely credential validity, before accepting a
message. Decide explicitly whether your ingest path (see
[`sensor-ingest-pipeline-workflow.md`](sensor-ingest-pipeline-workflow.md))
performs an active revocation check (e.g. a revocation list, or
short-lived tokens that require periodic reissue and simply expire if not
renewed) — or whether you're knowingly accepting the residual risk of
unenforced revocation for a specific, low-consequence data stream. The
latter can be a legitimate trade-off; leaving it undecided by default is
not.

## Adapt this to your setup — checklist

- [ ] Enrollment establishes both an identity and a credential backing it,
      sized to what the device class can actually support.
- [ ] Trust-anchor approach (physical vs. zero-touch) chosen based on
      fleet size and physical-access practicality, not by default.
- [ ] Hardware replacement includes explicit revocation of the old
      credential, not an assumption it'll be cleaned up eventually.
- [ ] All three decommissioning cases (planned, lost/stolen,
      failed-and-replaced) have a defined action, not one generic step.
- [ ] Confirmed whether the ingest path actively checks revocation status,
      or documented the residual risk if it only checks validity.
