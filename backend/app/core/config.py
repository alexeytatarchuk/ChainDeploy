from __future__ import annotations

import json
from functools import lru_cache

from pydantic import BaseModel, Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class AuthTokenConfig(BaseModel):
    actor: str
    roles: list[str] = Field(default_factory=list)


class Settings(BaseSettings):
    app_name: str = "ChainDeploy"
    app_env: str = "development"
    api_prefix: str = "/api/v1"
    log_level: str = "INFO"
    allowed_origins: str = "http://localhost:5173,http://localhost:3000"
    database_url: str = "postgresql+asyncpg://chaindeploy:chaindeploy@localhost:5432/chaindeploy"
    redis_url: str = "redis://localhost:6379/0"
    deployer_private_key: str = "0xREPLACE_WITH_PRIVATE_KEY"
    default_solc_version: str = "0.8.24"
    upload_storage_path: str = "data/contracts"
    ethereum_rpc_url: str = "https://eth-mainnet.g.alchemy.com/v2/replace-me"
    goerli_rpc_url: str = "https://eth-goerli.g.alchemy.com/v2/replace-me"
    polygon_rpc_url: str = "https://polygon-mainnet.g.alchemy.com/v2/replace-me"
    bsc_rpc_url: str = "https://bsc-dataseed.binance.org/"
    etherscan_api_key: str = ""
    polygonscan_api_key: str = ""
    bscscan_api_key: str = ""
    explorer_poll_interval_seconds: float = 2.0
    explorer_poll_retries: int = 15
    metrics_enabled: bool = True
    auth_tokens_json: str = (
        '{"local-admin-token":{"actor":"platform-admin","roles":["admin","deployer","auditor"]},'
        '"release-engineer-token":{"actor":"release-engineer","roles":["deployer"]},'
        '"audit-reader-token":{"actor":"audit-reader","roles":["auditor"]}}'
    )

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    @property
    def cors_origins(self) -> list[str]:
        return [origin.strip() for origin in self.allowed_origins.split(",") if origin.strip()]

    @property
    def auth_tokens(self) -> dict[str, AuthTokenConfig]:
        payload = json.loads(self.auth_tokens_json)
        return {token: AuthTokenConfig.model_validate(value) for token, value in payload.items()}


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    return Settings()
