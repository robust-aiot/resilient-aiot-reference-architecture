# Example: sensor pub/sub bridge

**Illustrative example, adapt to your setup — not a deployable component.**

`bridge.py` sketches the subscribe → transform → publish pattern discussed
in
[`../../docs/sensor-ingest-pipeline-workflow.md`](../../docs/sensor-ingest-pipeline-workflow.md):
a minimal, config-driven bridge that reads raw sensor messages from one
topic, applies a transform, and republishes to another topic (or a
different broker entirely, e.g. bridging a constrained field-side broker to
a platform-side one).

It is written against a generic pub/sub client interface rather than a
specific broker's SDK — swap in your broker's client (MQTT, NATS, etc.) at
the marked point. No real broker host, port, topic name, or credential is
hard-coded; everything environment-specific is read from configuration.
