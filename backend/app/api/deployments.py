from __future__ import annotations

from fastapi import APIRouter, Depends

from app.api.dependencies import get_deployment_service
from app.api.schemas import DeploymentListResponse, DeploymentRequest, DeploymentResponse
from app.services.deployer import DeploymentService

router = APIRouter()


@router.get("/deployments", response_model=DeploymentListResponse)
async def list_deployments(
    service: DeploymentService = Depends(get_deployment_service),
) -> DeploymentListResponse:
    deployments = await service.list_deployments()
    items = [
        DeploymentResponse(
            deployment_id=deployment.id,
            network=deployment.network,
            contract_name=deployment.contract_name,
            status=deployment.status,
            transaction_hash=deployment.transaction_hash,
            contract_address=deployment.contract_address,
            gas_estimate=deployment.gas_estimate,
            gas_used=deployment.gas_used,
            verified=deployment.verified,
            rollback_tx_hash=deployment.rollback_tx_hash,
            explorer_url=None,
            created_at=deployment.created_at,
        )
        for deployment in deployments
    ]
    return DeploymentListResponse(items=items)


@router.post("/deployments", response_model=DeploymentResponse)
async def deploy_contract(
    request: DeploymentRequest,
    service: DeploymentService = Depends(get_deployment_service),
) -> DeploymentResponse:
    return await service.deploy_contract(request, actor="system")
