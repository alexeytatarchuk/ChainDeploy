from __future__ import annotations

import uuid

from fastapi import APIRouter, Depends, File, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_compiler_service, get_contract_storage
from app.api.schemas import CompilationRequest, CompilationResponse, ContractUploadResponse
from app.core.database import get_session
from app.core.security import ActorContext, require_roles
from app.models.audit import AuditLogEntry
from app.services.compiler import SolidityCompilerService
from app.services.storage import ContractStorageService

router = APIRouter()


@router.post("/contracts/upload", response_model=ContractUploadResponse)
async def upload_contract(
    file: UploadFile = File(...),
    storage: ContractStorageService = Depends(get_contract_storage),
    session: AsyncSession = Depends(get_session),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> ContractUploadResponse:
    artifact = await storage.store_upload(file)
    session.add(
        AuditLogEntry(
            id=uuid.uuid4(),
            actor=actor.actor,
            action="contract.upload",
            subject_type="contract_artifact",
            subject_id=artifact.artifact_id,
            detail="Uploaded Solidity source artifact",
            payload={"filename": artifact.filename, "sha256": artifact.sha256},
        )
    )
    await session.commit()
    return ContractUploadResponse(
        artifact_id=artifact.artifact_id,
        filename=artifact.filename,
        sha256=artifact.sha256,
        storage_path=artifact.storage_path,
        received_at=artifact.received_at,
    )


@router.post("/contracts/compile", response_model=CompilationResponse)
async def compile_contract(
    request: CompilationRequest,
    compiler: SolidityCompilerService = Depends(get_compiler_service),
    session: AsyncSession = Depends(get_session),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> CompilationResponse:
    artifact = await compiler.compile_contract(request)
    session.add(
        AuditLogEntry(
            id=uuid.uuid4(),
            actor=actor.actor,
            action="contract.compile",
            subject_type="contract",
            subject_id=request.contract_name,
            detail="Compiled Solidity source into deployment artifact",
            payload={"compiler_version": artifact.compiler_version, "source_hash": artifact.source_hash},
        )
    )
    await session.commit()
    return CompilationResponse(artifact=artifact)
