from __future__ import annotations

import asyncio
import hashlib
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

from fastapi import UploadFile

from app.core.exceptions import StorageError, ValidationError


@dataclass(slots=True)
class StoredArtifact:
    artifact_id: str
    filename: str
    sha256: str
    storage_path: str
    received_at: datetime


class ContractStorageService:
    def __init__(self, root_path: str) -> None:
        self._root = Path(root_path)

    async def store_upload(self, upload: UploadFile) -> StoredArtifact:
        if upload.filename is None or not upload.filename.endswith(".sol"):
            raise ValidationError("Only Solidity source files are supported")

        payload = await upload.read()
        if not payload:
            raise ValidationError("Uploaded file is empty")

        digest = hashlib.sha256(payload).hexdigest()
        target_path = self._root / f"{digest}.sol"
        received_at = datetime.now(timezone.utc)

        try:
            await asyncio.to_thread(self._root.mkdir, parents=True, exist_ok=True)
            await asyncio.to_thread(target_path.write_bytes, payload)
        except OSError as exc:
            raise StorageError("Failed to persist uploaded contract", context={"path": str(target_path)}) from exc

        return StoredArtifact(
            artifact_id=digest[:16],
            filename=upload.filename,
            sha256=digest,
            storage_path=str(target_path),
            received_at=received_at,
        )
