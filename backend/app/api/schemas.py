from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel


class HealthResponse(BaseModel):
    service: str
    status: str
    environment: str
    timestamp: datetime
