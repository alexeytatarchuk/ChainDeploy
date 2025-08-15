from __future__ import annotations

from fastapi import Depends, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.database import get_session
from app.services.compiler import SolidityCompilerService
from app.services.deployer import DeploymentService, Web3ConnectionPool
from app.services.status import DeploymentStatusBroker
from app.services.storage import ContractStorageService
from app.services.verifier import EtherscanVerifier


def get_contract_storage(settings: Settings = Depends(get_settings)) -> ContractStorageService:
    return ContractStorageService(settings.upload_storage_path)


def get_compiler_service(settings: Settings = Depends(get_settings)) -> SolidityCompilerService:
    return SolidityCompilerService(settings)


def get_status_broker(request: Request) -> DeploymentStatusBroker:
    return request.app.state.status_broker


def get_connection_pool(request: Request) -> Web3ConnectionPool:
    return request.app.state.connection_pool


def get_verifier(settings: Settings = Depends(get_settings)) -> EtherscanVerifier:
    return EtherscanVerifier(settings)


async def get_deployment_service(
    session: AsyncSession = Depends(get_session),
    settings: Settings = Depends(get_settings),
    connection_pool: Web3ConnectionPool = Depends(get_connection_pool),
    status_broker: DeploymentStatusBroker = Depends(get_status_broker),
    verifier: EtherscanVerifier = Depends(get_verifier),
) -> DeploymentService:
    return DeploymentService(
        session=session,
        settings=settings,
        connection_pool=connection_pool,
        status_broker=status_broker,
        verifier=verifier,
    )
