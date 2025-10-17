from __future__ import annotations

from app.api.schemas import CompilationRequest
from app.core.config import Settings
from app.services import compiler as compiler_module
from app.services.compiler import SolidityCompilerService


async def test_compile_contract_returns_artifact(monkeypatch) -> None:
    monkeypatch.setattr(compiler_module, "install_solc", lambda version: None)
    monkeypatch.setattr(
        compiler_module,
        "compile_standard",
        lambda *_args, **_kwargs: {
            "contracts": {
                "Token.sol": {
                    "Token": {
                        "abi": [{"type": "constructor", "inputs": []}],
                        "evm": {
                            "bytecode": {"object": "6001"},
                            "deployedBytecode": {"object": "6002"}
                        }
                    }
                }
            },
            "errors": []
        },
    )

    service = SolidityCompilerService(Settings())
    artifact = await service.compile_contract(
        CompilationRequest(contract_name="Token", source_code="contract Token {}", source_filename="Token.sol")
    )

    assert artifact.contract_name == "Token"
    assert artifact.bytecode == "0x6001"
    assert artifact.deployed_bytecode == "0x6002"
