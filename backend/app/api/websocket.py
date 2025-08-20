from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app.services.status import DeploymentStatusBroker

router = APIRouter()


@router.websocket("/ws/deployments/{deployment_id}")
async def deployment_updates(websocket: WebSocket, deployment_id: UUID) -> None:
    await websocket.accept()
    broker = websocket.app.state.status_broker
    assert isinstance(broker, DeploymentStatusBroker)

    try:
        async for event in broker.subscribe(deployment_id):
            await websocket.send_json(event.model_dump(mode="json"))
    except WebSocketDisconnect:
        return
