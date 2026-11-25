# Example: internal-first time sync configuration

**Illustrative example, adapt to your setup — not a deployable component.**

`chrony-example.conf` sketches the internal-vs-external time source
decision from
[`../../docs/time-synchronization-workflow.md`](../../docs/time-synchronization-workflow.md#decision-internal-vs-external-time-source):
nodes sync against an internal time source (hosted on the observability
archetype) first, so routine sync only requires reaching a service inside
the platform rather than the internet — with external NTP pool servers
configured as a lower-preference fallback for whenever the internal
source itself needs to sync and connectivity allows.

Written for `chrony`, a common NTP client; adapt to whatever time-sync
daemon your OS actually uses (e.g. `ntpd`, `systemd-timesyncd`) — the
internal-source-first, external-as-fallback structure is the point, not
this specific tool.
