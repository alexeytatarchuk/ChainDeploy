from __future__ import annotations

from dataclasses import dataclass

from web3 import AsyncHTTPProvider, AsyncWeb3

from app.api.schemas import NetworkName
from app.core.config import Settings


@dataclass(frozen=True, slots=True)
class NetworkConfig:
    chain_id: int
    rpc_url: str


class Web3ConnectionPool:
    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._clients: dict[NetworkName, AsyncWeb3] = {}

    def network_config(self, network: NetworkName) -> NetworkConfig:
        mapping = {
            NetworkName.ethereum: NetworkConfig(chain_id=1, rpc_url=self._settings.ethereum_rpc_url),
            NetworkName.goerli: NetworkConfig(chain_id=5, rpc_url=self._settings.goerli_rpc_url),
            NetworkName.polygon: NetworkConfig(chain_id=137, rpc_url=self._settings.polygon_rpc_url),
            NetworkName.bsc: NetworkConfig(chain_id=56, rpc_url=self._settings.bsc_rpc_url),
        }
        return mapping[network]

    async def get_client(self, network: NetworkName) -> AsyncWeb3:
        client = self._clients.get(network)
        if client is None:
            config = self.network_config(network)
            client = AsyncWeb3(AsyncHTTPProvider(config.rpc_url))
            self._clients[network] = client
        return client

    async def close(self) -> None:
        self._clients.clear()
