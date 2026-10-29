# Sensor Ingest Pipeline Workflow

## Purpose / scope

Most AIoT platforms need a path from "a sensor or camera produced a
reading/event" to "that reading/event is durably stored and queryable."
This document covers the decision points in designing that path: broker
choice, bridging between brokers, and the split between real-time and
async processing.

## Decision: event bus / broker choice

**Lightweight pub/sub broker (e.g. MQTT-family)** — a good fit when
sensors themselves (not just the gateway) publish directly, since MQTT
clients are widely available on constrained microcontroller-class
hardware, and QoS levels 0–2 give a simple, well-understood delivery
guarantee spectrum.

**Stream-oriented broker with persistence (e.g. a JetStream-style
streaming layer)** — a better fit once you need consumers to replay
historical events, multiple independent consumer groups on the same
stream, or delivery guarantees beyond what a lightweight pub/sub broker
offers. This is usually the right choice for the archetype where
enrichment/inference consumers subscribe to the same event stream a
real-time detector publishes to (see
[`edge-inference-cluster.md` §4](edge-inference-cluster.md#4-core-software-role)).

**Bridging between the two** — if sensors publish over the lightweight
protocol close to where they're physically located, but downstream
processing lives on a different cluster/archetype using the
stream-oriented broker, a small bridge process that subscribes on one and
republishes on the other is a reasonable, low-complexity integration
point — cheaper than making every sensor-adjacent device speak the
stream-oriented protocol directly.

## Decision: two-stage vs. single-stage processing

A single-stage pipeline (sensor → broker → one consumer that does
everything: parse, enrich, store) is simplest, and is a reasonable default
until enrichment latency becomes a problem.

A **two-stage pipeline** decouples a fast, narrow real-time stage from a
slower, heavier enrichment stage:

1. **Real-time stage:** a lightweight process (or dedicated accelerator
   workload) does the minimum work needed to produce a structured event —
   e.g. run a small/fast model, extract a bounding box or reading, attach
   an identifier and timestamp — and publishes that structured event.
   Nothing here waits on a slow downstream call.
2. **Async enrichment stage:** one or more subscribers consume the
   structured event stream and do heavier work (a larger model, an
   external API call, a database write with joins) at whatever pace they
   can sustain, without blocking the real-time stage.

Split when: the heavy work's latency (seconds) is much larger than the
real-time stage's latency (milliseconds) and you don't want the real-time
stage's throughput bounded by the heavy work's speed. Don't split when the
two are already comparable in latency — the added complexity of two stages
and a broker between them isn't worth it.

## Decision: device/sensor identity

Every reading/event needs a stable identifier tying it back to its
originating device. Options, roughly in order of how much they assume
about the device:

- **A hardware identifier the device already has** (e.g. one derived from
  a network interface's MAC address) — no extra provisioning step, but
  ties identity to a physical interface that may change if hardware is
  swapped.
- **A provisioned identifier** (e.g. a UUID assigned at enrollment time,
  stored in the device's config) — decouples identity from physical
  hardware, at the cost of an enrollment step per device.
- **An external system's identifier** (e.g. a vendor cloud API's device
  ID, for devices integrated via that vendor's cloud rather than directly)
  — necessary when the device isn't reachable directly, but ties your
  identity scheme to that vendor's API remaining stable.

Whichever is chosen, keep a lookup table mapping the raw identifier to any
human-facing metadata (location, friendly name) separately from the
event/reading data itself — don't denormalize metadata into every event
row.

## Decision: token/credential rotation for cloud-integrated sensors

If any sensors are integrated via a vendor's cloud API rather than
connecting directly (necessary for some consumer-grade hardware), that
integration typically needs an OAuth token or API key that expires and
must be rotated. Store the current token in the cluster's secret store
(not in a ConfigMap or plain file) and have the bridge process update it
in place via the orchestrator's secret API when it rotates — don't rely on
manually refreshing a credential on an expiry schedule.

## Illustrative snippet

```python
# Illustrative only — adapt broker client, topic/subject naming, and
# payload schema to your own setup. Not a deployable service.

def on_message(raw_event: dict) -> None:
    reading = {
        "device_id": derive_device_id(raw_event),   # see identity options above
        "observed_at": raw_event["timestamp"],
        "metric": raw_event["metric"],
        "value": raw_event["value"],
    }
    publish("ingest.readings.example", reading)  # structured event out
```

## Adapt this to your setup — checklist

- [ ] Chosen a broker (or broker pair + bridge) based on whether replay
      and multi-consumer semantics are actually needed, not by default.
- [ ] Confirmed whether real-time and enrichment latencies actually differ
      enough to justify a two-stage split.
- [ ] Picked a device-identity scheme deliberately, and kept metadata
      separate from event data.
- [ ] Any cloud-integrated sensor's credentials are rotated via the
      cluster secret API, not a manual/ad-hoc process.
