from __future__ import annotations

import asyncio
import hashlib
from typing import Any

from solcx import compile_standard, install_solc
from solcx.exceptions import SolcError

from app.api.schemas import CompilationArtifact, CompilationRequest
from app.core.config import Settings
from app.core.exceptions import CompilationError


class SolidityCompilerService:
    def __init__(self, settings: Settings) -> None:
        self._settings = settings

    async def compile_contract(self, request: CompilationRequest) -> CompilationArtifact:
        compiler_version = request.solc_version or self._settings.default_solc_version
        await asyncio.to_thread(install_solc, compiler_version)

        source_hash = hashlib.sha256(request.source_code.encode("utf-8")).hexdigest()
        standard_input = {
            "language": "Solidity",
            "sources": {request.source_filename: {"content": request.source_code}},
            "settings": {
                "optimizer": {
                    "enabled": request.optimization.enabled,
                    "runs": request.optimization.runs,
                },
                "outputSelection": {
                    "*": {
                        "*": ["abi", "evm.bytecode.object", "evm.deployedBytecode.object"]
                    }
                },
            },
        }

        try:
            output = await asyncio.to_thread(
                compile_standard,
                standard_input,
                solc_version=compiler_version,
                allow_paths=".",
            )
        except SolcError as exc:
            raise CompilationError("Solidity compilation failed", context={"stderr": str(exc)}) from exc

        errors = output.get("errors", [])
        failures = [item for item in errors if item.get("severity") == "error"]
        if failures:
            raise CompilationError("Compilation produced errors", context={"errors": failures})

        warnings = [item.get("formattedMessage", "") for item in errors if item.get("severity") == "warning"]

        compiled_contract = output["contracts"][request.source_filename][request.contract_name]
        abi: list[dict[str, Any]] = compiled_contract["abi"]
        bytecode = compiled_contract["evm"]["bytecode"]["object"]
        deployed_bytecode = compiled_contract["evm"]["deployedBytecode"]["object"]

        return CompilationArtifact(
            contract_name=request.contract_name,
            abi=abi,
            bytecode=f"0x{bytecode}",
            deployed_bytecode=f"0x{deployed_bytecode}",
            compiler_version=compiler_version,
            source_hash=source_hash,
            warnings=warnings,
        )
