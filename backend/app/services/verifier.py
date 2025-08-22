from __future__ import annotations

from dataclasses import dataclass

import httpx

from app.api.schemas import NetworkName
from app.core.config import Settings
from app.core.exceptions import VerificationError


@dataclass(frozen=True, slots=True)
class ExplorerTarget:
    api_url: str
    browser_url: str
    api_key: str


class EtherscanVerifier:
    def __init__(self, settings: Settings) -> None:
        self._targets = {
            NetworkName.ethereum: ExplorerTarget(
                api_url="https://api.etherscan.io/api",
                browser_url="https://etherscan.io/address",
                api_key=settings.etherscan_api_key,
            ),
            NetworkName.goerli: ExplorerTarget(
                api_url="https://api-goerli.etherscan.io/api",
                browser_url="https://goerli.etherscan.io/address",
                api_key=settings.etherscan_api_key,
            ),
            NetworkName.polygon: ExplorerTarget(
                api_url="https://api.polygonscan.com/api",
                browser_url="https://polygonscan.com/address",
                api_key=settings.polygonscan_api_key,
            ),
            NetworkName.bsc: ExplorerTarget(
                api_url="https://api.bscscan.com/api",
                browser_url="https://bscscan.com/address",
                api_key=settings.bscscan_api_key,
            ),
        }

    def explorer_url(self, network: NetworkName, contract_address: str) -> str:
        return f"{self._targets[network].browser_url}/{contract_address}"

    async def verify_contract(
        self,
        *,
        network: NetworkName,
        contract_address: str,
        source_code: str,
        contract_name: str,
        compiler_version: str,
    ) -> bool:
        target = self._targets[network]
        if not target.api_key:
            return False

        payload = {
            "apikey": target.api_key,
            "module": "contract",
            "action": "verifysourcecode",
            "contractaddress": contract_address,
            "sourceCode": source_code,
            "codeformat": "solidity-single-file",
            "contractname": contract_name,
            "compilerversion": f"v{compiler_version}",
        }

        async with httpx.AsyncClient(timeout=15.0) as client:
            response = await client.post(target.api_url, data=payload)

        if response.status_code >= 400:
            raise VerificationError(
                "Explorer verification request failed",
                context={"status_code": response.status_code, "body": response.text},
            )

        body = response.json()
        return str(body.get("status")) == "1" or "pending" in str(body.get("result", "")).lower()
