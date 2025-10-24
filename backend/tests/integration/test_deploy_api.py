from __future__ import annotations

import uuid
from datetime import datetime, timezone

import pytest
from httpx import ASGITransport, AsyncClient

from app.api.dependencies import get_deployment_service
from app.api.schemas import DeploymentResponse, DeploymentStatus, NetworkName
from app.main import app


class FakeDeploymentService:
    async def list_deployments(self, **_kwargs):
        return []

    async def deploy_contract(self, request, actor: str) -> DeploymentResponse:
        return DeploymentResponse(
            deployment_id=uuid.uuid4(),
            network=request.network,
            contract_name=request.contract_name,
            status=DeploymentStatus.succeeded,
            transaction_hash="0xabc",
            contract_address="0x123",
            gas_estimate=210000,
            gas_used=200000,
            verified=True,
            rollback_tx_hash=None,
            explorer_url="https://etherscan.io/address/0x123",
            created_at=datetime.now(timezone.utc),
        )

    async def estimate_gas(self, _request):
        raise AssertionError("estimate_gas should not be called")

    async def rollback_deployment(self, _deployment_id, _request, _actor):
        raise AssertionError("rollback_deployment should not be called")


@pytest.mark.asyncio
async def test_deploy_endpoint_returns_created_deployment() -> None:
    app.dependency_overrides[get_deployment_service] = lambda: FakeDeploymentService()

    payload = {
        "network": NetworkName.polygon,
        "contract_name": "Token",
        "abi": [],
        "bytecode": "0x6001",
        "constructor_args": [],
        "source_code": "contract Token {}",
        "compiler_version": "0.8.24",
        "verify_after_deploy": True,
        "metadata": {}
    }

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://testserver") as client:
        response = await client.post(
            "/api/v1/deployments",
            headers={"Authorization": "Bearer local-admin-token"},
            json=payload,
        )

    assert response.status_code == 200
    assert response.json()["status"] == "succeeded"
    app.dependency_overrides.clear()
