from __future__ import annotations

import asyncio
import json
import uuid
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Any

from eth_account import Account
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from web3 import AsyncHTTPProvider, AsyncWeb3

from app.api.schemas import (
    DeploymentRequest,
    DeploymentResponse,
    DeploymentStatus,
    DeploymentStatusEvent,
    GasEstimateRequest,
    GasEstimateResponse,
    NetworkName,
    RollbackRequest,
)
from app.core.config import Settings
from app.core.exceptions import DeploymentError, ValidationError
from app.models.audit import AuditLogEntry
from app.models.deployment import DeploymentEvent, DeploymentRecord
from app.services import metrics
from app.services.status import DeploymentStatusBroker
from app.services.verifier import EtherscanVerifier


@dataclass(frozen=True, slots=True)
class NetworkConfig:
    chain_id: int
    rpc_url: str


def buffered_gas_limit(node_estimate: int, bytecode: str, constructor_args: list[Any]) -> int:
    normalized_bytecode = bytecode[2:] if bytecode.startswith("0x") else bytecode
    bytecode_cost_floor = max((len(normalized_bytecode) // 2) * 16, 250_000)
    constructor_weight = max(len(json.dumps(constructor_args, default=str)), 1)
    complexity_multiplier = min(1.9, 1.0 + constructor_weight / 4096)
    conservative_estimate = int(max(node_estimate, bytecode_cost_floor) * complexity_multiplier)
    return int(max(conservative_estimate, node_estimate + 35_000) * 1.20)


class Web3ConnectionPool:
    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._clients: dict[NetworkName, AsyncWeb3] = {}
        self._locks: dict[NetworkName, asyncio.Lock] = defaultdict(asyncio.Lock)

    def network_config(self, network: NetworkName) -> NetworkConfig:
        mapping = {
            NetworkName.ethereum: NetworkConfig(chain_id=1, rpc_url=self._settings.ethereum_rpc_url),
            NetworkName.goerli: NetworkConfig(chain_id=5, rpc_url=self._settings.goerli_rpc_url),
            NetworkName.polygon: NetworkConfig(chain_id=137, rpc_url=self._settings.polygon_rpc_url),
            NetworkName.bsc: NetworkConfig(chain_id=56, rpc_url=self._settings.bsc_rpc_url),
        }
        return mapping[network]

    async def get_client(self, network: NetworkName) -> AsyncWeb3:
        cached = self._clients.get(network)
        if cached is not None:
            return cached

        async with self._locks[network]:
            cached = self._clients.get(network)
            if cached is not None:
                return cached

            config = self.network_config(network)
            client = AsyncWeb3(
                AsyncHTTPProvider(
                    config.rpc_url,
                    request_kwargs={"timeout": 30, "headers": {"x-chaindeploy-pool": network.value}},
                )
            )
            self._clients[network] = client
            return client

    async def close(self) -> None:
        self._clients.clear()


class DeploymentService:
    def __init__(
        self,
        *,
        session: AsyncSession,
        settings: Settings,
        connection_pool: Web3ConnectionPool,
        status_broker: DeploymentStatusBroker,
        verifier: EtherscanVerifier,
    ) -> None:
        self._session = session
        self._settings = settings
        self._connection_pool = connection_pool
        self._status_broker = status_broker
        self._verifier = verifier

    async def list_deployments(
        self,
        *,
        network: NetworkName | None = None,
        status: DeploymentStatus | None = None,
    ) -> list[DeploymentRecord]:
        query = select(DeploymentRecord).order_by(DeploymentRecord.created_at.desc())
        if network is not None:
            query = query.where(DeploymentRecord.network == network.value)
        if status is not None:
            query = query.where(DeploymentRecord.status == status.value)
        result = await self._session.execute(query)
        return list(result.scalars().all())

    async def get_deployment(self, deployment_id: uuid.UUID) -> DeploymentRecord | None:
        return await self._session.get(DeploymentRecord, deployment_id)

    async def estimate_gas(self, request: GasEstimateRequest) -> GasEstimateResponse:
        client = await self._connection_pool.get_client(request.network)
        config = self._connection_pool.network_config(request.network)
        account = Account.from_key(self._settings.deployer_private_key)
        nonce = await client.eth.get_transaction_count(account.address)
        contract = client.eth.contract(abi=request.abi, bytecode=request.bytecode)
        transaction = await contract.constructor(*request.constructor_args).build_transaction(
            {
                "from": account.address,
                "nonce": nonce,
                "chainId": config.chain_id,
            }
        )

        node_estimate = await client.eth.estimate_gas(transaction)
        gas_limit = buffered_gas_limit(node_estimate, request.bytecode, request.constructor_args)
        gas_price = int(await client.eth.gas_price)
        latest_block = await client.eth.get_block("latest")
        base_fee = int(latest_block.get("baseFeePerGas", gas_price))

        return GasEstimateResponse(
            network=request.network,
            base_fee_wei=base_fee,
            gas_price_wei=gas_price,
            gas_limit=gas_limit,
            max_total_cost_wei=gas_limit * gas_price,
            confidence="high" if gas_limit > node_estimate else "medium",
        )

    async def deploy_contract(self, request: DeploymentRequest, actor: str) -> DeploymentResponse:
        record = DeploymentRecord(
            id=uuid.uuid4(),
            contract_name=request.contract_name,
            network=request.network.value,
            source_hash=str(abs(hash(request.source_code))),
            compiler_version=request.compiler_version,
            requested_by=actor,
            abi=request.abi,
            bytecode=request.bytecode,
            constructor_args=request.constructor_args,
            metadata=request.metadata,
            rollback_plan=request.rollback_plan.model_dump() if request.rollback_plan else None,
            status="queued",
        )
        self._session.add(record)
        await self._session.flush()
        metrics.deployment_started(request.network.value)
        await self._record_event(record, DeploymentStatus.queued, "Deployment queued")
        await self._audit("deployment.requested", actor, "deployment", str(record.id), request.model_dump())

        try:
            gas_estimate = await self.estimate_gas(
                GasEstimateRequest(
                    network=request.network,
                    abi=request.abi,
                    bytecode=request.bytecode,
                    constructor_args=request.constructor_args,
                )
            )
            record.gas_estimate = gas_estimate.gas_limit
            record.status = "deploying"
            await self._record_event(record, DeploymentStatus.deploying, "Broadcasting deployment transaction")

            client = await self._connection_pool.get_client(request.network)
            config = self._connection_pool.network_config(request.network)
            account = Account.from_key(self._settings.deployer_private_key)
            contract = client.eth.contract(abi=request.abi, bytecode=request.bytecode)
            nonce = await client.eth.get_transaction_count(account.address)
            transaction = await contract.constructor(*request.constructor_args).build_transaction(
                {
                    "from": account.address,
                    "nonce": nonce,
                    "chainId": config.chain_id,
                    "gas": gas_estimate.gas_limit,
                    "gasPrice": gas_estimate.gas_price_wei,
                }
            )

            signed_transaction = account.sign_transaction(transaction)
            tx_hash = await client.eth.send_raw_transaction(signed_transaction.raw_transaction)
            record.transaction_hash = tx_hash.hex()

            receipt = await client.eth.wait_for_transaction_receipt(tx_hash, timeout=180)
            if int(receipt["status"]) != 1:
                raise DeploymentError("Deployment transaction reverted", context={"tx_hash": tx_hash.hex()})

            record.status = "succeeded"
            record.contract_address = receipt["contractAddress"]
            record.gas_used = int(receipt["gasUsed"])

            if request.verify_after_deploy:
                record.status = "verifying"
                await self._record_event(
                    record,
                    DeploymentStatus.verifying,
                    "Submitting explorer verification request",
                )
                record.verified = await self._verifier.verify_contract(
                    network=request.network,
                    contract_address=record.contract_address,
                    source_code=request.source_code,
                    contract_name=request.contract_name,
                    compiler_version=request.compiler_version,
                )
                record.status = "succeeded"

            await self._record_event(record, DeploymentStatus.succeeded, "Deployment completed successfully")
            await self._audit(
                "deployment.succeeded",
                actor,
                "deployment",
                str(record.id),
                {"network": request.network.value, "transaction_hash": record.transaction_hash},
            )
            await self._session.commit()
            metrics.deployment_finished(request.network.value, "succeeded", record.gas_used, request.contract_name)
            return self._to_response(record, request.network)
        except Exception as exc:
            record.status = "failed"
            record.error_message = str(exc)
            await self._record_event(record, DeploymentStatus.failed, "Deployment failed")
            await self._audit(
                "deployment.failed",
                actor,
                "deployment",
                str(record.id),
                {"error": str(exc)},
            )
            await self._session.commit()
            metrics.deployment_finished(request.network.value, "failed", None, request.contract_name)
            raise

    async def rollback_deployment(
        self,
        deployment_id: uuid.UUID,
        request: RollbackRequest,
        actor: str,
    ) -> DeploymentResponse:
        record = await self._session.get(DeploymentRecord, deployment_id)
        if record is None:
            raise ValidationError("Unknown deployment identifier")
        if record.status not in {"failed", "succeeded"}:
            raise ValidationError("Rollback is only supported for failed or succeeded deployments")

        rollback_plan = request.override_plan.model_dump() if request.override_plan else record.rollback_plan
        if rollback_plan and rollback_plan.get("target_address") and rollback_plan.get("call_data"):
            client = await self._connection_pool.get_client(NetworkName(record.network))
            account = Account.from_key(self._settings.deployer_private_key)
            nonce = await client.eth.get_transaction_count(account.address)
            transaction = {
                "to": rollback_plan["target_address"],
                "data": rollback_plan["call_data"],
                "value": int(rollback_plan.get("value_wei", 0)),
                "nonce": nonce,
                "chainId": self._connection_pool.network_config(NetworkName(record.network)).chain_id,
                "gasPrice": int(await client.eth.gas_price),
            }
            estimated = await client.eth.estimate_gas({"from": account.address, **transaction})
            transaction["gas"] = int(estimated * 1.15)
            signed_transaction = account.sign_transaction(transaction)
            rollback_hash = await client.eth.send_raw_transaction(signed_transaction.raw_transaction)
            record.rollback_tx_hash = rollback_hash.hex()

        record.status = "rolled_back"
        await self._record_event(record, DeploymentStatus.rolled_back, request.reason)
        await self._audit(
            "deployment.rollback",
            actor,
            "deployment",
            str(record.id),
            {"reason": request.reason, "operator_notes": request.operator_notes},
        )
        await self._session.commit()
        return self._to_response(record, NetworkName(record.network))

    async def _record_event(
        self,
        record: DeploymentRecord,
        status: DeploymentStatus,
        detail: str,
    ) -> None:
        event = DeploymentEvent(
            id=uuid.uuid4(),
            deployment_id=record.id,
            status=status.value,
            detail=detail,
            payload={
                "transaction_hash": record.transaction_hash,
                "contract_address": record.contract_address,
                "gas_used": record.gas_used,
            },
        )
        self._session.add(event)
        await self._session.flush()
        await self._status_broker.publish(
            DeploymentStatusEvent(
                deployment_id=record.id,
                status=status,
                detail=detail,
                timestamp=datetime.now(timezone.utc),
                transaction_hash=record.transaction_hash,
                contract_address=record.contract_address,
                gas_used=record.gas_used,
            )
        )

    async def _audit(
        self,
        action: str,
        actor: str,
        subject_type: str,
        subject_id: str,
        payload: dict[str, Any],
    ) -> None:
        self._session.add(
            AuditLogEntry(
                id=uuid.uuid4(),
                actor=actor,
                action=action,
                subject_type=subject_type,
                subject_id=subject_id,
                detail=action.replace(".", " "),
                payload=json.loads(json.dumps(payload, default=str)),
            )
        )
        await self._session.flush()

    def _to_response(self, record: DeploymentRecord, network: NetworkName) -> DeploymentResponse:
        explorer_url = None
        if record.contract_address:
            explorer_url = self._verifier.explorer_url(network, record.contract_address)

        return DeploymentResponse(
            deployment_id=record.id,
            network=network,
            contract_name=record.contract_name,
            status=DeploymentStatus(record.status),
            transaction_hash=record.transaction_hash,
            contract_address=record.contract_address,
            gas_estimate=record.gas_estimate,
            gas_used=record.gas_used,
            verified=record.verified,
            rollback_tx_hash=record.rollback_tx_hash,
            explorer_url=explorer_url,
            created_at=record.created_at,
        )
