from __future__ import annotations

import asyncio
from collections.abc import AsyncIterator
from uuid import UUID

import redis.asyncio as redis

from app.api.schemas import DeploymentStatusEvent


class DeploymentStatusBroker:
    def __init__(self, redis_url: str) -> None:
        self._redis = redis.from_url(redis_url, decode_responses=True)

    @staticmethod
    def channel_for(deployment_id: UUID) -> str:
        return f"deployments:{deployment_id}"

    async def publish(self, event: DeploymentStatusEvent) -> None:
        await self._redis.publish(self.channel_for(event.deployment_id), event.model_dump_json())

    async def subscribe(self, deployment_id: UUID) -> AsyncIterator[DeploymentStatusEvent]:
        pubsub = self._redis.pubsub()
        await pubsub.subscribe(self.channel_for(deployment_id))
        try:
            while True:
                message = await pubsub.get_message(ignore_subscribe_messages=True, timeout=1.0)
                if message and message["type"] == "message":
                    yield DeploymentStatusEvent.model_validate_json(message["data"])
                await asyncio.sleep(0.25)
        finally:
            await pubsub.unsubscribe(self.channel_for(deployment_id))
            await pubsub.close()

    async def close(self) -> None:
        await self._redis.aclose()
