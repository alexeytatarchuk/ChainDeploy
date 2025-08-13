from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Any
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class NetworkName(str, Enum):
    ethereum = "ethereum"
    goerli = "goerli"
    polygon = "polygon"
    bsc = "bsc"


class DeploymentStatus(str, Enum):
    queued = "queued"
    compiling = "compiling"
    deploying = "deploying"
    verifying = "verifying"
    succeeded = "succeeded"
    failed = "failed"
    rolled_back = "rolled_back"


class HealthResponse(BaseModel):
    service: str
    status: str
    environment: str
    timestamp: datetime


class ContractUploadResponse(BaseModel):
    artifact_id: str
    filename: str
    sha256: str
    storage_path: str
    received_at: datetime


class CompilationOptimization(BaseModel):
    enabled: bool = True
    runs: int = 200


class CompilationRequest(BaseModel):
    contract_name: str
    source_code: str
    source_filename: str = "Contract.sol"
    solc_version: str | None = None
    optimization: CompilationOptimization = Field(default_factory=CompilationOptimization)


class CompilationArtifact(BaseModel):
    contract_name: str
    abi: list[dict[str, Any]]
    bytecode: str
    deployed_bytecode: str
    compiler_version: str
    source_hash: str
    warnings: list[str] = Field(default_factory=list)


class CompilationResponse(BaseModel):
    artifact: CompilationArtifact


class RollbackPlan(BaseModel):
    target_address: str | None = None
    call_data: str | None = None
    value_wei: int = 0


class DeploymentRequest(BaseModel):
    network: NetworkName
    contract_name: str
    abi: list[dict[str, Any]]
    bytecode: str
    constructor_args: list[Any] = Field(default_factory=list)
    source_code: str
    compiler_version: str
    verify_after_deploy: bool = True
    metadata: dict[str, Any] = Field(default_factory=dict)
    rollback_plan: RollbackPlan | None = None


class DeploymentResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    deployment_id: UUID
    network: NetworkName
    contract_name: str
    status: DeploymentStatus
    transaction_hash: str | None = None
    contract_address: str | None = None
    gas_estimate: int | None = None
    gas_used: int | None = None
    verified: bool = False
    rollback_tx_hash: str | None = None
    explorer_url: str | None = None
    created_at: datetime | None = None


class DeploymentListResponse(BaseModel):
    items: list[DeploymentResponse]


class DeploymentStatusEvent(BaseModel):
    deployment_id: UUID
    status: DeploymentStatus
    detail: str
    timestamp: datetime
    transaction_hash: str | None = None
    contract_address: str | None = None
    gas_used: int | None = None


class GasEstimateRequest(BaseModel):
    network: NetworkName
    abi: list[dict[str, Any]]
    bytecode: str
    constructor_args: list[Any] = Field(default_factory=list)


class GasEstimateResponse(BaseModel):
    network: NetworkName
    base_fee_wei: int
    gas_price_wei: int
    gas_limit: int
    max_total_cost_wei: int
    confidence: str


class RollbackRequest(BaseModel):
    reason: str
    operator_notes: str | None = None
    override_plan: RollbackPlan | None = None


class AuditLogItem(BaseModel):
    id: UUID
    actor: str
    action: str
    subject_type: str
    subject_id: str
    payload: dict[str, Any]
    created_at: datetime


class AuditLogResponse(BaseModel):
    items: list[AuditLogItem]
