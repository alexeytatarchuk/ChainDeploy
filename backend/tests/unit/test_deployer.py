from __future__ import annotations

from app.api.schemas import NetworkName
from app.core.config import Settings
from app.services.deployer import Web3ConnectionPool, buffered_gas_limit


async def test_web3_connection_pool_reuses_clients() -> None:
    pool = Web3ConnectionPool(Settings())

    async def fake_get_client() -> tuple[object, object]:
        first = await pool.get_client(NetworkName.polygon)
        second = await pool.get_client(NetworkName.polygon)
        return first, second

    first, second = await fake_get_client()
    assert first is second


def test_buffered_gas_limit_handles_complex_contracts() -> None:
    gas_limit = buffered_gas_limit(
        150_000,
        "0x" + ("60" * 40_000),
        [{"recipient": "0xabc", "amount": 10}] * 24,
    )

    assert gas_limit > 180_000
