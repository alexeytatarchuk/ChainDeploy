from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.dependencies import get_deployment_service
from app.api.schemas import (
    DeploymentListResponse,
    DeploymentRequest,
    DeploymentResponse,
    DeploymentStatus,
    GasEstimateRequest,
    GasEstimateResponse,
    NetworkName,
    RollbackRequest,
)
from app.core.security import ActorContext, require_roles
from app.services.deployer import DeploymentService

router = APIRouter()


@router.get("/deployments", response_model=DeploymentListResponse)
async def list_deployments(
    network: NetworkName | None = Query(default=None),
    status: DeploymentStatus | None = Query(default=None),
    service: DeploymentService = Depends(get_deployment_service),
    _: ActorContext = Depends(require_roles("admin", "deployer", "auditor")),
) -> DeploymentListResponse:
    deployments = await service.list_deployments(network=network, status=status)
    items = [service._to_response(deployment, NetworkName(deployment.network)) for deployment in deployments]
    return DeploymentListResponse(items=items)


@router.post("/deployments", response_model=DeploymentResponse)
async def deploy_contract(
    request: DeploymentRequest,
    service: DeploymentService = Depends(get_deployment_service),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> DeploymentResponse:
    return await service.deploy_contract(request, actor=actor.actor)


@router.post("/deployments/gas-estimate", response_model=GasEstimateResponse)
async def estimate_deployment_gas(
    request: GasEstimateRequest,
    service: DeploymentService = Depends(get_deployment_service),
    _: ActorContext = Depends(require_roles("admin", "deployer", "auditor")),
) -> GasEstimateResponse:
    return await service.estimate_gas(request)


@router.post("/deployments/{deployment_id}/rollback", response_model=DeploymentResponse)
async def rollback_deployment(
    deployment_id: UUID,
    request: RollbackRequest,
    service: DeploymentService = Depends(get_deployment_service),
    actor: ActorContext = Depends(require_roles("admin")),
) -> DeploymentResponse:
    return await service.rollback_deployment(deployment_id, request, actor.actor)
