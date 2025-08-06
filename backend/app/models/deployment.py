from __future__ import annotations

import enum
import uuid
from typing import Any

from sqlalchemy import Enum, Integer, JSON, String, Text, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, TimestampMixin


class DeploymentStatus(str, enum.Enum):
    queued = "queued"
    deploying = "deploying"
    succeeded = "succeeded"
    failed = "failed"


class DeploymentRecord(TimestampMixin, Base):
    __tablename__ = "deployments"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    contract_name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    network: Mapped[str] = mapped_column(String(32), nullable=False, index=True)
    source_hash: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    compiler_version: Mapped[str] = mapped_column(String(32), nullable=False)
    abi: Mapped[list[dict[str, Any]]] = mapped_column(JSON, default=list)
    bytecode: Mapped[str] = mapped_column(Text, nullable=False)
    constructor_args: Mapped[list[Any]] = mapped_column(JSON, default=list)
    status: Mapped[DeploymentStatus] = mapped_column(Enum(DeploymentStatus), default=DeploymentStatus.queued)
    transaction_hash: Mapped[str | None] = mapped_column(String(132), nullable=True)
    contract_address: Mapped[str | None] = mapped_column(String(64), nullable=True)
    gas_estimate: Mapped[int | None] = mapped_column(Integer, nullable=True)
    gas_used: Mapped[int | None] = mapped_column(Integer, nullable=True)
    requested_by: Mapped[str] = mapped_column(String(255), nullable=False, default="system")
