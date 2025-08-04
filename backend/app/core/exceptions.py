from __future__ import annotations

from typing import Any


class ChainDeployError(Exception):
    def __init__(
        self,
        detail: str,
        *,
        code: str,
        status_code: int,
        context: dict[str, Any] | None = None,
    ) -> None:
        super().__init__(detail)
        self.detail = detail
        self.code = code
        self.status_code = status_code
        self.context = context or {}


class ValidationError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="validation_error", status_code=400, context=context)


class AuthorizationError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="authorization_error", status_code=403, context=context)


class StorageError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="storage_error", status_code=500, context=context)


class CompilationError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="compilation_error", status_code=422, context=context)


class DeploymentError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="deployment_error", status_code=502, context=context)


class VerificationError(ChainDeployError):
    def __init__(self, detail: str, *, context: dict[str, Any] | None = None) -> None:
        super().__init__(detail, code="verification_error", status_code=502, context=context)
