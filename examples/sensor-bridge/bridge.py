"""Illustrative example only — adapt to your setup, not a deployable component.

Minimal subscribe -> transform -> publish bridge pattern for moving sensor
messages between topics (or between a field-side and platform-side
broker). Written against a generic pub/sub client protocol; swap in your
broker's real client (e.g. an MQTT or NATS client library) at the marked
point below.
"""

from __future__ import annotations

import json
import os
from dataclasses import dataclass
from typing import Any, Callable, Protocol

import yaml


class PubSubClient(Protocol):
    """Minimal interface a real broker client (MQTT/NATS/etc.) must satisfy."""

    def subscribe(self, topic: str, qos: int, on_message: Callable[[bytes], None]) -> None: ...
    def publish(self, topic: str, payload: bytes, qos: int) -> None: ...
    def connect(self, host: str, port: int, password: str | None) -> None: ...


def identity(payload: dict[str, Any]) -> dict[str, Any]:
    return payload


def add_ingest_timestamp(payload: dict[str, Any]) -> dict[str, Any]:
    import time

    return {**payload, "ingested_at": time.time()}


TRANSFORMS: dict[str, Callable[[dict[str, Any]], dict[str, Any]]] = {
    "identity": identity,
    "add_ingest_timestamp": add_ingest_timestamp,
}


@dataclass
class BridgeConfig:
    broker_host: str
    broker_port: int
    broker_password_env_var: str
    subscribe_topic: str
    subscribe_qos: int
    publish_topic: str
    publish_qos: int
    transform_name: str

    @classmethod
    def from_file(cls, path: str) -> "BridgeConfig":
        with open(path) as f:
            raw = yaml.safe_load(f)
        return cls(
            broker_host=raw["broker"]["host"],
            broker_port=raw["broker"]["port"],
            broker_password_env_var=raw["broker"]["auth_env_var"],
            subscribe_topic=raw["subscribe"]["topic"],
            subscribe_qos=raw["subscribe"]["qos"],
            publish_topic=raw["publish"]["topic"],
            publish_qos=raw["publish"]["qos"],
            transform_name=raw["transform"]["name"],
        )


def run(client: PubSubClient, config: BridgeConfig) -> None:
    transform = TRANSFORMS[config.transform_name]
    password = os.environ.get(config.broker_password_env_var)
    client.connect(config.broker_host, config.broker_port, password)

    def on_message(raw_payload: bytes) -> None:
        payload = json.loads(raw_payload)
        transformed = transform(payload)
        client.publish(
            config.publish_topic,
            json.dumps(transformed).encode("utf-8"),
            qos=config.publish_qos,
        )

    client.subscribe(config.subscribe_topic, config.subscribe_qos, on_message)


if __name__ == "__main__":
    # Swap in a real client here, e.g.:
    #   from your_broker_sdk import Client as RealPubSubClient
    #   client = RealPubSubClient()
    raise SystemExit(
        "This is an illustrative example — wire in a real PubSubClient "
        "implementation before running."
    )
