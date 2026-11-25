# Example: default-deny network policy with explicit allow

**Illustrative example, adapt to your setup — not a deployable component.**

`default-deny.yaml` and `allow-observability-scrape.yaml` sketch the
containment pattern discussed in
[`../../docs/compromised-node-containment-workflow.md`](../../docs/compromised-node-containment-workflow.md#decision-containment-must-not-depend-on-the-nodes-cooperation):
deny all ingress/egress in a namespace by default, then add explicit,
narrow allow rules for the traffic that's actually needed. The value of
this pattern is that it holds regardless of what's running inside the
namespace — it doesn't depend on a possibly-compromised workload
cooperating with any in-node control.

Written against generic Kubernetes `NetworkPolicy` resources; adapt
selectors, ports, and namespace names to your own cluster. Whether a
`NetworkPolicy` object is actually enforced depends on your CNI plugin
supporting it — confirm that before relying on this pattern.
