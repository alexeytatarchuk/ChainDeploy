from __future__ import annotations

from fastapi import APIRouter, Depends, File, UploadFile

from app.api.dependencies import get_compiler_service, get_contract_storage
from app.api.schemas import CompilationRequest, CompilationResponse, ContractUploadResponse
from app.services.compiler import SolidityCompilerService
from app.services.storage import ContractStorageService

router = APIRouter()


@router.post("/contracts/upload", response_model=ContractUploadResponse)
async def upload_contract(
    file: UploadFile = File(...),
    storage: ContractStorageService = Depends(get_contract_storage),
) -> ContractUploadResponse:
    artifact = await storage.store_upload(file)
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
) -> CompilationResponse:
    artifact = await compiler.compile_contract(request)
    return CompilationResponse(artifact=artifact)
