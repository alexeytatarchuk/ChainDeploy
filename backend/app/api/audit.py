from __future__ import annotations

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.schemas import AuditLogItem, AuditLogResponse
from app.core.database import get_session
from app.core.security import ActorContext, require_roles
from app.models.audit import AuditLogEntry

router = APIRouter()


@router.get("/audit/events", response_model=AuditLogResponse)
async def list_audit_events(
    limit: int = Query(default=50, ge=1, le=250),
    session: AsyncSession = Depends(get_session),
    _: ActorContext = Depends(require_roles("admin", "auditor")),
) -> AuditLogResponse:
    result = await session.execute(
        select(AuditLogEntry).order_by(AuditLogEntry.created_at.desc()).limit(limit)
    )
    entries = list(result.scalars().all())
    return AuditLogResponse(
        items=[
            AuditLogItem(
                id=entry.id,
                actor=entry.actor,
                action=entry.action,
                subject_type=entry.subject_type,
                subject_id=entry.subject_id,
                payload=entry.payload,
                created_at=entry.created_at,
            )
            for entry in entries
        ]
    )
