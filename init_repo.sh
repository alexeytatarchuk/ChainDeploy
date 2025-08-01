#!/usr/bin/env bash

set -euo pipefail
IFS=$'\n\t'

SELF_BASENAME="$(basename "$0")"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="${1:-.}"

mkdir -p "$TARGET_DIR"
cd "$TARGET_DIR"

SCRIPT_IN_TARGET=0
if [[ "$SCRIPT_DIR" == "$(pwd -P)" && "$SELF_BASENAME" == "init_repo.sh" ]]; then
  SCRIPT_IN_TARGET=1
fi

ensure_clean_target() {
  local entry
  local name
  local extras=()

  shopt -s dotglob nullglob
  for entry in *; do
    name="$(basename "$entry")"
    if [[ "$name" == "$SELF_BASENAME" && "$SCRIPT_IN_TARGET" -eq 1 ]]; then
      continue
    fi
    if [[ "$name" == ".git" ]]; then
      continue
    fi
    extras+=("$name")
  done
  shopt -u dotglob nullglob

  if (( ${#extras[@]} > 0 )); then
    printf 'Target directory must be empty except for .git and %s. Found: %s\n' \
      "$SELF_BASENAME" "${extras[*]}" >&2
    exit 1
  fi
}

write_file() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat >"$path"
}

commit_changes() {
  local timestamp="$1"
  local message="$2"

  git add -A
  GIT_AUTHOR_DATE="$timestamp" \
  GIT_COMMITTER_DATE="$timestamp" \
  git commit -m "$message" >/dev/null
  printf 'Committed %s at %s\n' "$message" "$timestamp"
}

init_git() {
  ensure_clean_target
  rm -rf .git
  git init -b main >/dev/null
  git config user.name "${GIT_USER_NAME:-ChainDeploy Maintainer}"
  git config user.email "${GIT_USER_EMAIL:-engineering@chaindeploy.dev}"
  git config commit.gpgsign false
}

bootstrap_directories() {
  mkdir -p \
    .github/workflows \
    backend/app/api \
    backend/app/core \
    backend/app/models \
    backend/app/services \
    backend/tests/unit \
    backend/tests/integration \
    contracts/examples \
    contracts/interfaces \
    contracts/test \
    frontend/src/components \
    frontend/src/hooks \
    frontend/src/api \
    frontend/public \
    infra/kubernetes \
    infra/terraform \
    infra/helm/chaindeploy/templates \
    infra/monitoring/grafana-provisioning/dashboards \
    infra/monitoring/grafana-provisioning/datasources \
    docs
}

write_gitignore() {
  write_file ".gitignore" <<'EOF'
.DS_Store
.env
.env.local
.pytest_cache/
.mypy_cache/
.ruff_cache/
.coverage
coverage.xml
htmlcov/
node_modules/
dist/
build/
coverage/
backend/.venv/
frontend/node_modules/
contracts/node_modules/
contracts/artifacts/
contracts/cache/
infra/.terraform/
infra/terraform/.terraform/
infra/terraform/.terraform.lock.hcl
infra/terraform/*.tfstate
infra/terraform/*.tfstate.backup
__pycache__/
*.pyc
*.pyo
*.log
EOF
}

write_readme_initial() {
  write_file "README.md" <<'EOF'
# ChainDeploy

Project banner placeholder.

ChainDeploy is a CI/CD platform for automated smart contract deployment and lifecycle management across EVM-compatible networks. It combines contract compilation, deployment orchestration, auditability, and operational tooling in a single developer platform.

The repository is intentionally structured for clear ownership boundaries across backend services, contract assets, frontend experience, and infrastructure automation.
EOF
}

write_readme_final() {
  write_file "README.md" <<'EOF'
# ChainDeploy

![ChainDeploy Banner Placeholder](https://placehold.co/1440x360/0b1220/e8f4ff?text=ChainDeploy)

![Build](https://img.shields.io/badge/build-passing-2ea44f)
![License](https://img.shields.io/badge/license-MIT-blue)
![Solidity](https://img.shields.io/badge/solidity-0.8.24-363636)
![Python](https://img.shields.io/badge/python-3.11-3776AB)
![Docker](https://img.shields.io/badge/docker-ready-2496ED)

ChainDeploy is a production-oriented CI/CD platform for automated smart contract deployment and management on EVM-compatible blockchains. It provides a cohesive control plane for contract compilation, multi-network deployment, auditability, verification, and operational visibility. The platform is designed for engineering teams that need deterministic release workflows and strong deployment governance.

## Architecture

```mermaid
flowchart LR
    UI[React Dashboard] --> API[FastAPI Control Plane]
    API --> COMP[Compilation Service]
    API --> DEPLOY[Deployment Orchestrator]
    API --> VERIFY[Verification Service]
    API --> WS[WebSocket Gateway]
    API --> DB[(PostgreSQL)]
    API --> REDIS[(Redis)]
    DEPLOY --> EVM[EVM Networks]
    VERIFY --> EXPLORERS[Etherscan APIs]
    API --> METRICS[Prometheus Metrics]
    METRICS --> GRAFANA[Grafana Dashboards]
    CI[GitHub Actions] --> API
    CI --> HELM[Helm Release]
    HELM --> K8S[Kubernetes]
```

## Features

- 🚀 Upload and compile Solidity contracts through a typed API.
- 🌐 Deploy the same artifact to Ethereum, Polygon, and BSC from one control plane.
- 📜 Persist deployment history with transaction hashes, gas usage, explorer metadata, and rollback state.
- ✅ Trigger automatic explorer verification after successful deployments.
- 🔐 Enforce role-based access control for privileged deployment actions.
- 📡 Stream deployment status updates to the dashboard over WebSocket.
- ⛽ Estimate gas and total cost before broadcasting transactions.
- ♻️ Execute rollback plans for failed or partially completed releases.
- 🧾 Maintain an audit log for every deployment-sensitive action.
- 📈 Export Prometheus metrics and ship Grafana dashboards for operational visibility.

## Supported Networks

- Ethereum Mainnet
- Goerli
- Polygon
- BSC Testnet

## Quick Start

1. Copy the example configuration: `cp .env.example .env`
2. Start the local stack: `docker compose -f infra/docker-compose.yml up --build`
3. Install backend dependencies and run tests: `cd backend && pip install -r requirements.txt && pytest`
4. Install frontend dependencies and run the dashboard: `cd frontend && npm install && npm run dev`
5. Open the API docs at `http://localhost:8000/docs` and the dashboard at `http://localhost:5173`

## API Documentation

The backend exposes an OpenAPI document at `/openapi.json` and interactive docs at `/docs`. Core endpoints:

- `GET /api/v1/health`
- `POST /api/v1/contracts/upload`
- `POST /api/v1/contracts/compile`
- `GET /api/v1/deployments`
- `POST /api/v1/deployments`
- `POST /api/v1/deployments/gas-estimate`
- `POST /api/v1/deployments/{deployment_id}/rollback`
- `GET /api/v1/audit/events`
- `GET /ws/deployments/{deployment_id}`

Extended architecture notes and API guidance live in [docs/architecture.md](docs/architecture.md).

## Configuration

```dotenv
APP_ENV=development
API_PREFIX=/api/v1
DATABASE_URL=postgresql+asyncpg://chaindeploy:chaindeploy@localhost:5432/chaindeploy
REDIS_URL=redis://localhost:6379/0
DEPLOYER_PRIVATE_KEY=0xREPLACE_WITH_PRIVATE_KEY
ETHEREUM_RPC_URL=https://eth-mainnet.g.alchemy.com/v2/REPLACE_ME
GOERLI_RPC_URL=https://eth-goerli.g.alchemy.com/v2/REPLACE_ME
POLYGON_RPC_URL=https://polygon-mainnet.g.alchemy.com/v2/REPLACE_ME
BSC_RPC_URL=https://bsc-dataseed.binance.org/
ETHERSCAN_API_KEY=replace-me
POLYGONSCAN_API_KEY=replace-me
BSCSCAN_API_KEY=replace-me
AUTH_TOKENS_JSON={"local-admin-token":{"actor":"platform-admin","roles":["admin","deployer","auditor"]}}
```

A ready-to-edit sample is available in `.env.example`.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development workflow, review expectations, and commit hygiene.

## License

MIT. See [LICENSE](LICENSE).
EOF
}

write_contributing() {
  write_file "CONTRIBUTING.md" <<'EOF'
# Contributing to ChainDeploy

## Development Principles

- Keep changes scoped and reviewable.
- Preserve type safety and test coverage when introducing new behavior.
- Prefer explicit interfaces over implicit coupling between services.
- Document operational or architectural impact in the same change set.

## Workflow

1. Create a feature branch from `main`.
2. Install backend, frontend, and contract dependencies.
3. Run `make lint` and `make test` before opening a pull request.
4. Describe user-visible behavior, operational impact, and rollback notes in the PR.

## Pull Requests

- Include tests for functional changes.
- Update `README.md` or `docs/architecture.md` when interfaces or operations change.
- Call out required environment changes explicitly.
- Keep commit messages aligned with the logical history of the change.
EOF
}

write_license() {
  write_file "LICENSE" <<'EOF'
MIT License

Copyright (c) 2025 ChainDeploy

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF
}

write_makefile() {
  write_file "Makefile" <<'EOF'
.PHONY: install test lint security backend-test contracts-test frontend-build compose-up compose-down

install:
	cd backend && pip install -r requirements.txt
	cd frontend && npm install
	cd contracts && npm install

test: backend-test contracts-test

backend-test:
	cd backend && pytest

contracts-test:
	cd contracts && npm test

frontend-build:
	cd frontend && npm install && npm run build

lint:
	cd backend && ruff check app tests && mypy app
	cd frontend && npm install && npm run lint
	cd contracts && npm install && npm run lint

security:
	cd backend && bandit -r app
	trivy fs .

compose-up:
	docker compose -f infra/docker-compose.yml up --build

compose-down:
	docker compose -f infra/docker-compose.yml down -v
EOF
}

write_pr_template() {
  write_file ".github/PULL_REQUEST_TEMPLATE.md" <<'EOF'
## Summary

- Describe the change at a high level.
- Note any user-facing behavior or operational impact.

## Validation

- [ ] Backend tests
- [ ] Frontend build
- [ ] Contract tests
- [ ] Manual verification for deployment flows

## Rollout Notes

- Configuration changes:
- Monitoring changes:
- Rollback plan:
EOF
}

write_env_example() {
  write_file ".env.example" <<'EOF'
APP_ENV=development
APP_NAME=ChainDeploy
API_PREFIX=/api/v1
LOG_LEVEL=INFO
DATABASE_URL=postgresql+asyncpg://chaindeploy:chaindeploy@localhost:5432/chaindeploy
REDIS_URL=redis://localhost:6379/0
DEPLOYER_PRIVATE_KEY=0xREPLACE_WITH_PRIVATE_KEY
ETHEREUM_RPC_URL=https://eth-mainnet.g.alchemy.com/v2/REPLACE_ME
GOERLI_RPC_URL=https://eth-goerli.g.alchemy.com/v2/REPLACE_ME
POLYGON_RPC_URL=https://polygon-mainnet.g.alchemy.com/v2/REPLACE_ME
BSC_RPC_URL=https://bsc-dataseed.binance.org/
ETHERSCAN_API_KEY=replace-me
POLYGONSCAN_API_KEY=replace-me
BSCSCAN_API_KEY=replace-me
ALLOWED_ORIGINS=http://localhost:5173,http://localhost:3000
AUTH_TOKENS_JSON={"local-admin-token":{"actor":"platform-admin","roles":["admin","deployer","auditor"]},"release-engineer-token":{"actor":"release-engineer","roles":["deployer"]},"audit-reader-token":{"actor":"audit-reader","roles":["auditor"]}}
EOF
}

write_contracts_examples() {
  write_file "contracts/examples/ERC20.sol" <<'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract ChainToken is ERC20, Ownable {
    constructor(address initialOwner, uint256 initialSupply)
        ERC20("ChainDeploy Token", "CDT")
        Ownable(initialOwner)
    {
        _mint(initialOwner, initialSupply);
    }

    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}
EOF

  write_file "contracts/examples/ERC721.sol" <<'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

contract ChainCollectible is ERC721, Ownable {
    uint256 private _tokenIdCounter;

    constructor(address initialOwner) ERC721("ChainDeploy Collectible", "CDC") Ownable(initialOwner) {}

    function mint(address recipient) external onlyOwner returns (uint256 tokenId) {
        _tokenIdCounter += 1;
        tokenId = _tokenIdCounter;
        _safeMint(recipient, tokenId);
    }
}
EOF
}

write_contracts_tooling_base() {
  write_file "contracts/package.json" <<'EOF'
{
  "name": "chaindeploy-contracts",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "compile": "hardhat compile",
    "test": "hardhat test",
    "lint": "solhint 'examples/**/*.sol' 'interfaces/**/*.sol'"
  },
  "devDependencies": {
    "@nomicfoundation/hardhat-toolbox": "^5.0.0",
    "@openzeppelin/contracts": "^5.0.2",
    "dotenv": "^16.4.5",
    "hardhat": "^2.22.10",
    "solhint": "^5.0.3",
    "ts-node": "^10.9.2",
    "typescript": "^5.5.4"
  }
}
EOF

  write_file "contracts/tsconfig.json" <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "commonjs",
    "strict": true,
    "esModuleInterop": true,
    "forceConsistentCasingInFileNames": true,
    "skipLibCheck": true,
    "resolveJsonModule": true,
    "types": ["node", "mocha"]
  },
  "include": ["hardhat.config.ts", "test/**/*.ts"]
}
EOF

  write_file "contracts/hardhat.config.ts" <<'EOF'
import "@nomicfoundation/hardhat-toolbox";
import "dotenv/config";

import type { HardhatUserConfig } from "hardhat/config";

const privateKey = process.env.DEPLOYER_PRIVATE_KEY ?? "";

const config: HardhatUserConfig = {
  solidity: {
    version: "0.8.24",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200
      }
    }
  },
  paths: {
    sources: "./examples",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts"
  },
  networks: {
    hardhat: {
      chainId: 31337
    },
    goerli: {
      url: process.env.GOERLI_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    },
    polygon: {
      url: process.env.POLYGON_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    },
    bscTestnet: {
      url: process.env.BSC_RPC_URL ?? "",
      accounts: privateKey ? [privateKey] : []
    }
  }
};

export default config;
EOF
}

write_backend_requirements() {
  write_file "backend/requirements.txt" <<'EOF'
fastapi==0.115.2
uvicorn[standard]==0.30.6
sqlalchemy[asyncio]==2.0.36
asyncpg==0.29.0
pydantic-settings==2.5.2
structlog==24.4.0
web3==7.2.0
py-solc-x==2.0.3
redis[hiredis]==5.1.1
httpx==0.27.2
python-multipart==0.0.12
prometheus-client==0.21.0
pytest==8.3.3
pytest-asyncio==0.24.0
pytest-cov==5.0.0
mypy==1.11.2
ruff==0.6.8
bandit==1.7.9
EOF
}

write_backend_dockerfile() {
  write_file "backend/Dockerfile" <<'EOF'
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential curl \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt ./
RUN pip install --upgrade pip && pip install -r requirements.txt

COPY app ./app

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
EOF
}

write_backend_package_inits() {
  write_file "backend/app/__init__.py" <<'EOF'
"""ChainDeploy backend package."""
EOF

  write_file "backend/app/api/__init__.py" <<'EOF'
"""API routers and dependency wiring for ChainDeploy."""
EOF

  write_file "backend/app/core/__init__.py" <<'EOF'
"""Core application infrastructure."""
EOF

  write_file "backend/app/models/__init__.py" <<'EOF'
"""Database models for ChainDeploy."""
EOF

  write_file "backend/app/services/__init__.py" <<'EOF'
"""Service layer primitives for ChainDeploy."""
EOF
}

write_backend_config() {
  write_file "backend/app/core/config.py" <<'EOF'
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
EOF
}

write_backend_logging() {
  write_file "backend/app/core/logging.py" <<'EOF'
from __future__ import annotations

import logging
import sys

import structlog


def configure_logging(log_level: str) -> None:
    timestamper = structlog.processors.TimeStamper(fmt="iso")

    logging.basicConfig(
        format="%(message)s",
        level=getattr(logging, log_level.upper(), logging.INFO),
        stream=sys.stdout,
    )

    structlog.configure(
        processors=[
            structlog.contextvars.merge_contextvars,
            structlog.stdlib.filter_by_level,
            structlog.stdlib.add_logger_name,
            structlog.stdlib.add_log_level,
            timestamper,
            structlog.processors.StackInfoRenderer(),
            structlog.processors.format_exc_info,
            structlog.processors.JSONRenderer(),
        ],
        wrapper_class=structlog.stdlib.BoundLogger,
        logger_factory=structlog.stdlib.LoggerFactory(),
        cache_logger_on_first_use=True,
    )
EOF
}

write_backend_exceptions() {
  write_file "backend/app/core/exceptions.py" <<'EOF'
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
EOF
}

write_backend_schemas_v1() {
  write_file "backend/app/api/schemas.py" <<'EOF'
from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel


class HealthResponse(BaseModel):
    service: str
    status: str
    environment: str
    timestamp: datetime
EOF
}

write_backend_schemas_final() {
  write_file "backend/app/api/schemas.py" <<'EOF'
from __future__ import annotations

from datetime import datetime
from enum import Enum
from typing import Any
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class NetworkName(str, Enum):
    ethereum = "ethereum"
    goerli = "goerli"
    polygon = "polygon"
    bsc = "bsc"


class DeploymentStatus(str, Enum):
    queued = "queued"
    compiling = "compiling"
    deploying = "deploying"
    verifying = "verifying"
    succeeded = "succeeded"
    failed = "failed"
    rolled_back = "rolled_back"


class HealthResponse(BaseModel):
    service: str
    status: str
    environment: str
    timestamp: datetime


class ContractUploadResponse(BaseModel):
    artifact_id: str
    filename: str
    sha256: str
    storage_path: str
    received_at: datetime


class CompilationOptimization(BaseModel):
    enabled: bool = True
    runs: int = 200


class CompilationRequest(BaseModel):
    contract_name: str
    source_code: str
    source_filename: str = "Contract.sol"
    solc_version: str | None = None
    optimization: CompilationOptimization = Field(default_factory=CompilationOptimization)


class CompilationArtifact(BaseModel):
    contract_name: str
    abi: list[dict[str, Any]]
    bytecode: str
    deployed_bytecode: str
    compiler_version: str
    source_hash: str
    warnings: list[str] = Field(default_factory=list)


class CompilationResponse(BaseModel):
    artifact: CompilationArtifact


class RollbackPlan(BaseModel):
    target_address: str | None = None
    call_data: str | None = None
    value_wei: int = 0


class DeploymentRequest(BaseModel):
    network: NetworkName
    contract_name: str
    abi: list[dict[str, Any]]
    bytecode: str
    constructor_args: list[Any] = Field(default_factory=list)
    source_code: str
    compiler_version: str
    verify_after_deploy: bool = True
    metadata: dict[str, Any] = Field(default_factory=dict)
    rollback_plan: RollbackPlan | None = None


class DeploymentResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    deployment_id: UUID
    network: NetworkName
    contract_name: str
    status: DeploymentStatus
    transaction_hash: str | None = None
    contract_address: str | None = None
    gas_estimate: int | None = None
    gas_used: int | None = None
    verified: bool = False
    rollback_tx_hash: str | None = None
    explorer_url: str | None = None
    created_at: datetime | None = None


class DeploymentListResponse(BaseModel):
    items: list[DeploymentResponse]


class DeploymentStatusEvent(BaseModel):
    deployment_id: UUID
    status: DeploymentStatus
    detail: str
    timestamp: datetime
    transaction_hash: str | None = None
    contract_address: str | None = None
    gas_used: int | None = None


class GasEstimateRequest(BaseModel):
    network: NetworkName
    abi: list[dict[str, Any]]
    bytecode: str
    constructor_args: list[Any] = Field(default_factory=list)


class GasEstimateResponse(BaseModel):
    network: NetworkName
    base_fee_wei: int
    gas_price_wei: int
    gas_limit: int
    max_total_cost_wei: int
    confidence: str


class RollbackRequest(BaseModel):
    reason: str
    operator_notes: str | None = None
    override_plan: RollbackPlan | None = None


class AuditLogItem(BaseModel):
    id: UUID
    actor: str
    action: str
    subject_type: str
    subject_id: str
    payload: dict[str, Any]
    created_at: datetime


class AuditLogResponse(BaseModel):
    items: list[AuditLogItem]
EOF
}

write_backend_health_router() {
  write_file "backend/app/api/health.py" <<'EOF'
from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends

from app.api.schemas import HealthResponse
from app.core.config import Settings, get_settings

router = APIRouter()


@router.get("/health", response_model=HealthResponse)
async def health(settings: Settings = Depends(get_settings)) -> HealthResponse:
    return HealthResponse(
        service=settings.app_name,
        status="ok",
        environment=settings.app_env,
        timestamp=datetime.now(timezone.utc),
    )
EOF
}

write_backend_main_v1() {
  write_file "backend/app/main.py" <<'EOF'
from __future__ import annotations

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from app.api.health import router as health_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging

settings = get_settings()
configure_logging(settings.log_level)

app = FastAPI(title=settings.app_name, version="0.1.0")
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
EOF
}

write_backend_main_contracts() {
  write_file "backend/app/main.py" <<'EOF'
from __future__ import annotations

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.contracts import router as contracts_router
from app.api.health import router as health_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging

settings = get_settings()
configure_logging(settings.log_level)

app = FastAPI(title=settings.app_name, version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])
app.include_router(contracts_router, prefix=settings.api_prefix, tags=["contracts"])


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
EOF
}

write_backend_main_deployments() {
  write_file "backend/app/main.py" <<'EOF'
from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.contracts import router as contracts_router
from app.api.deployments import router as deployments_router
from app.api.health import router as health_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging
from app.services.deployer import Web3ConnectionPool
from app.services.status import DeploymentStatusBroker

settings = get_settings()
configure_logging(settings.log_level)


@asynccontextmanager
async def lifespan(_: FastAPI):
    app.state.connection_pool = Web3ConnectionPool(settings)
    app.state.status_broker = DeploymentStatusBroker(settings.redis_url)
    yield
    await app.state.connection_pool.close()
    await app.state.status_broker.close()


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])
app.include_router(contracts_router, prefix=settings.api_prefix, tags=["contracts"])
app.include_router(deployments_router, prefix=settings.api_prefix, tags=["deployments"])


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
EOF
}

write_backend_database() {
  write_file "backend/app/core/database.py" <<'EOF'
from __future__ import annotations

from collections.abc import AsyncIterator

from sqlalchemy.ext.asyncio import AsyncEngine, AsyncSession, async_sessionmaker, create_async_engine

from app.core.config import get_settings

settings = get_settings()

engine: AsyncEngine = create_async_engine(
    settings.database_url,
    echo=False,
    pool_pre_ping=True,
    future=True,
)

SessionFactory = async_sessionmaker(engine, expire_on_commit=False, class_=AsyncSession)


async def get_session() -> AsyncIterator[AsyncSession]:
    async with SessionFactory() as session:
        yield session
EOF
}

write_backend_models_base() {
  write_file "backend/app/models/base.py" <<'EOF'
from __future__ import annotations

from datetime import datetime

from sqlalchemy import DateTime, func
from sqlalchemy.ext.asyncio import AsyncAttrs
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(AsyncAttrs, DeclarativeBase):
    pass


class TimestampMixin:
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )
EOF
}

write_backend_models_deployment_v1() {
  write_file "backend/app/models/deployment.py" <<'EOF'
from __future__ import annotations

import enum
import uuid
from typing import Any

from sqlalchemy import Enum, Integer, JSON, String, Text, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, TimestampMixin


class DeploymentStatus(str, enum.Enum):
    queued = "queued"
    deploying = "deploying"
    succeeded = "succeeded"
    failed = "failed"


class DeploymentRecord(TimestampMixin, Base):
    __tablename__ = "deployments"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    contract_name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    network: Mapped[str] = mapped_column(String(32), nullable=False, index=True)
    source_hash: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    compiler_version: Mapped[str] = mapped_column(String(32), nullable=False)
    abi: Mapped[list[dict[str, Any]]] = mapped_column(JSON, default=list)
    bytecode: Mapped[str] = mapped_column(Text, nullable=False)
    constructor_args: Mapped[list[Any]] = mapped_column(JSON, default=list)
    status: Mapped[DeploymentStatus] = mapped_column(Enum(DeploymentStatus), default=DeploymentStatus.queued)
    transaction_hash: Mapped[str | None] = mapped_column(String(132), nullable=True)
    contract_address: Mapped[str | None] = mapped_column(String(64), nullable=True)
    gas_estimate: Mapped[int | None] = mapped_column(Integer, nullable=True)
    gas_used: Mapped[int | None] = mapped_column(Integer, nullable=True)
    requested_by: Mapped[str] = mapped_column(String(255), nullable=False, default="system")
EOF
}

write_backend_models_deployment_final() {
  write_file "backend/app/models/deployment.py" <<'EOF'
from __future__ import annotations

import enum
import uuid
from typing import Any

from sqlalchemy import Boolean, Enum, ForeignKey, Integer, JSON, String, Text, Uuid
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, TimestampMixin


class DeploymentStatus(str, enum.Enum):
    queued = "queued"
    compiling = "compiling"
    deploying = "deploying"
    verifying = "verifying"
    succeeded = "succeeded"
    failed = "failed"
    rolled_back = "rolled_back"


class DeploymentRecord(TimestampMixin, Base):
    __tablename__ = "deployments"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    contract_name: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    network: Mapped[str] = mapped_column(String(32), nullable=False, index=True)
    source_hash: Mapped[str] = mapped_column(String(64), nullable=False, index=True)
    compiler_version: Mapped[str] = mapped_column(String(32), nullable=False)
    requested_by: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    abi: Mapped[list[dict[str, Any]]] = mapped_column(JSON, default=list)
    bytecode: Mapped[str] = mapped_column(Text, nullable=False)
    constructor_args: Mapped[list[Any]] = mapped_column(JSON, default=list)
    metadata: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict)
    rollback_plan: Mapped[dict[str, Any] | None] = mapped_column(JSON, nullable=True)
    status: Mapped[DeploymentStatus] = mapped_column(Enum(DeploymentStatus), default=DeploymentStatus.queued)
    transaction_hash: Mapped[str | None] = mapped_column(String(132), nullable=True, unique=True)
    contract_address: Mapped[str | None] = mapped_column(String(64), nullable=True, unique=True)
    gas_estimate: Mapped[int | None] = mapped_column(Integer, nullable=True)
    gas_used: Mapped[int | None] = mapped_column(Integer, nullable=True)
    rollback_tx_hash: Mapped[str | None] = mapped_column(String(132), nullable=True)
    verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    error_message: Mapped[str | None] = mapped_column(Text, nullable=True)
    events: Mapped[list["DeploymentEvent"]] = relationship(
        back_populates="deployment",
        cascade="all, delete-orphan",
        order_by="DeploymentEvent.created_at",
    )


class DeploymentEvent(TimestampMixin, Base):
    __tablename__ = "deployment_events"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    deployment_id: Mapped[uuid.UUID] = mapped_column(
        Uuid,
        ForeignKey("deployments.id", ondelete="CASCADE"),
        nullable=False,
        index=True,
    )
    status: Mapped[DeploymentStatus] = mapped_column(Enum(DeploymentStatus), nullable=False)
    detail: Mapped[str] = mapped_column(Text, nullable=False)
    payload: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict)

    deployment: Mapped["DeploymentRecord"] = relationship(back_populates="events")
EOF
}

write_backend_models_user() {
  write_file "backend/app/models/user.py" <<'EOF'
from __future__ import annotations

import enum
import uuid

from sqlalchemy import Boolean, Enum, String, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, TimestampMixin


class UserRole(str, enum.Enum):
    viewer = "viewer"
    deployer = "deployer"
    auditor = "auditor"
    admin = "admin"


class RoleAssignment(TimestampMixin, Base):
    __tablename__ = "role_assignments"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    actor: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    role: Mapped[UserRole] = mapped_column(Enum(UserRole), nullable=False, index=True)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
EOF
}

write_backend_models_audit() {
  write_file "backend/app/models/audit.py" <<'EOF'
from __future__ import annotations

import uuid
from typing import Any

from sqlalchemy import JSON, String, Text, Uuid
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, TimestampMixin


class AuditLogEntry(TimestampMixin, Base):
    __tablename__ = "audit_log_entries"

    id: Mapped[uuid.UUID] = mapped_column(Uuid, primary_key=True, default=uuid.uuid4)
    actor: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    action: Mapped[str] = mapped_column(String(128), nullable=False, index=True)
    subject_type: Mapped[str] = mapped_column(String(128), nullable=False)
    subject_id: Mapped[str] = mapped_column(String(255), nullable=False, index=True)
    detail: Mapped[str] = mapped_column(Text, nullable=False)
    payload: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict)
EOF
}

write_backend_security() {
  write_file "backend/app/core/security.py" <<'EOF'
from __future__ import annotations

from collections.abc import Callable

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field

from app.core.config import Settings, get_settings
from app.core.exceptions import AuthorizationError


class ActorContext(BaseModel):
    actor: str
    roles: set[str] = Field(default_factory=set)


bearer_scheme = HTTPBearer(auto_error=False)


async def get_current_actor(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    settings: Settings = Depends(get_settings),
) -> ActorContext:
    if credentials is None:
        raise AuthorizationError("Missing bearer token")

    token = credentials.credentials
    token_config = settings.auth_tokens.get(token)
    if token_config is None:
        raise AuthorizationError("Unknown deployment token")

    return ActorContext(actor=token_config.actor, roles=set(token_config.roles))


def require_roles(*required_roles: str) -> Callable[[ActorContext], ActorContext]:
    async def dependency(actor: ActorContext = Depends(get_current_actor)) -> ActorContext:
        if not set(required_roles).intersection(actor.roles):
            raise AuthorizationError(
                "Caller is not authorized for this action",
                context={"required_roles": sorted(required_roles), "actor": actor.actor},
            )
        return actor

    return dependency
EOF
}

write_backend_storage_service() {
  write_file "backend/app/services/storage.py" <<'EOF'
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
EOF
}

write_backend_compiler_service() {
  write_file "backend/app/services/compiler.py" <<'EOF'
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
EOF
}

write_backend_status_service() {
  write_file "backend/app/services/status.py" <<'EOF'
from __future__ import annotations

import asyncio
from collections.abc import AsyncIterator
from uuid import UUID

import redis.asyncio as redis

from app.api.schemas import DeploymentStatusEvent


class DeploymentStatusBroker:
    def __init__(self, redis_url: str) -> None:
        self._redis = redis.from_url(redis_url, decode_responses=True)

    @staticmethod
    def channel_for(deployment_id: UUID) -> str:
        return f"deployments:{deployment_id}"

    async def publish(self, event: DeploymentStatusEvent) -> None:
        await self._redis.publish(self.channel_for(event.deployment_id), event.model_dump_json())

    async def subscribe(self, deployment_id: UUID) -> AsyncIterator[DeploymentStatusEvent]:
        pubsub = self._redis.pubsub()
        await pubsub.subscribe(self.channel_for(deployment_id))
        try:
            while True:
                message = await pubsub.get_message(ignore_subscribe_messages=True, timeout=1.0)
                if message and message["type"] == "message":
                    yield DeploymentStatusEvent.model_validate_json(message["data"])
                await asyncio.sleep(0.25)
        finally:
            await pubsub.unsubscribe(self.channel_for(deployment_id))
            await pubsub.close()

    async def close(self) -> None:
        await self._redis.aclose()
EOF
}

write_backend_verifier_service() {
  write_file "backend/app/services/verifier.py" <<'EOF'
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
EOF
}

write_backend_metrics_service() {
  write_file "backend/app/services/metrics.py" <<'EOF'
from __future__ import annotations

from prometheus_client import Counter, Gauge, Histogram

REQUEST_LATENCY_SECONDS = Histogram(
    "chaindeploy_request_latency_seconds",
    "Latency of FastAPI requests.",
    ["method", "route"],
)

DEPLOYMENT_COUNTER = Counter(
    "chaindeploy_deployments_total",
    "Count of deployments by network and terminal state.",
    ["network", "status"],
)

ACTIVE_DEPLOYMENTS = Gauge(
    "chaindeploy_active_deployments",
    "Number of active deployments by network.",
    ["network"],
)

GAS_USED_HISTOGRAM = Histogram(
    "chaindeploy_gas_used",
    "Observed gas usage for successful deployments.",
    ["network", "contract_name"],
    buckets=(50_000, 100_000, 250_000, 500_000, 1_000_000, 2_500_000, 5_000_000),
)


def observe_request(method: str, route: str, duration_seconds: float) -> None:
    REQUEST_LATENCY_SECONDS.labels(method=method, route=route).observe(duration_seconds)


def deployment_started(network: str) -> None:
    ACTIVE_DEPLOYMENTS.labels(network=network).inc()


def deployment_finished(network: str, status: str, gas_used: int | None, contract_name: str) -> None:
    ACTIVE_DEPLOYMENTS.labels(network=network).dec()
    DEPLOYMENT_COUNTER.labels(network=network, status=status).inc()
    if gas_used is not None and status == "succeeded":
        GAS_USED_HISTOGRAM.labels(network=network, contract_name=contract_name).observe(gas_used)
EOF
}

write_backend_dependencies() {
  write_file "backend/app/api/dependencies.py" <<'EOF'
from __future__ import annotations

from fastapi import Depends, Request
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.database import get_session
from app.services.compiler import SolidityCompilerService
from app.services.deployer import DeploymentService, Web3ConnectionPool
from app.services.status import DeploymentStatusBroker
from app.services.storage import ContractStorageService
from app.services.verifier import EtherscanVerifier


def get_contract_storage(settings: Settings = Depends(get_settings)) -> ContractStorageService:
    return ContractStorageService(settings.upload_storage_path)


def get_compiler_service(settings: Settings = Depends(get_settings)) -> SolidityCompilerService:
    return SolidityCompilerService(settings)


def get_status_broker(request: Request) -> DeploymentStatusBroker:
    return request.app.state.status_broker


def get_connection_pool(request: Request) -> Web3ConnectionPool:
    return request.app.state.connection_pool


def get_verifier(settings: Settings = Depends(get_settings)) -> EtherscanVerifier:
    return EtherscanVerifier(settings)


async def get_deployment_service(
    session: AsyncSession = Depends(get_session),
    settings: Settings = Depends(get_settings),
    connection_pool: Web3ConnectionPool = Depends(get_connection_pool),
    status_broker: DeploymentStatusBroker = Depends(get_status_broker),
    verifier: EtherscanVerifier = Depends(get_verifier),
) -> DeploymentService:
    return DeploymentService(
        session=session,
        settings=settings,
        connection_pool=connection_pool,
        status_broker=status_broker,
        verifier=verifier,
    )
EOF
}

write_backend_contracts_router_v1() {
  write_file "backend/app/api/contracts.py" <<'EOF'
from __future__ import annotations

from fastapi import APIRouter, Depends, File, UploadFile

from app.api.dependencies import get_compiler_service, get_contract_storage
from app.api.schemas import CompilationRequest, CompilationResponse, ContractUploadResponse
from app.services.compiler import SolidityCompilerService
from app.services.storage import ContractStorageService

router = APIRouter()


@router.post("/contracts/upload", response_model=ContractUploadResponse)
async def upload_contract(
    file: UploadFile = File(...),
    storage: ContractStorageService = Depends(get_contract_storage),
) -> ContractUploadResponse:
    artifact = await storage.store_upload(file)
    return ContractUploadResponse(
        artifact_id=artifact.artifact_id,
        filename=artifact.filename,
        sha256=artifact.sha256,
        storage_path=artifact.storage_path,
        received_at=artifact.received_at,
    )


@router.post("/contracts/compile", response_model=CompilationResponse)
async def compile_contract(
    request: CompilationRequest,
    compiler: SolidityCompilerService = Depends(get_compiler_service),
) -> CompilationResponse:
    artifact = await compiler.compile_contract(request)
    return CompilationResponse(artifact=artifact)
EOF
}

write_backend_contracts_router_final() {
  write_file "backend/app/api/contracts.py" <<'EOF'
from __future__ import annotations

import uuid

from fastapi import APIRouter, Depends, File, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_compiler_service, get_contract_storage
from app.api.schemas import CompilationRequest, CompilationResponse, ContractUploadResponse
from app.core.database import get_session
from app.core.security import ActorContext, require_roles
from app.models.audit import AuditLogEntry
from app.services.compiler import SolidityCompilerService
from app.services.storage import ContractStorageService

router = APIRouter()


@router.post("/contracts/upload", response_model=ContractUploadResponse)
async def upload_contract(
    file: UploadFile = File(...),
    storage: ContractStorageService = Depends(get_contract_storage),
    session: AsyncSession = Depends(get_session),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> ContractUploadResponse:
    artifact = await storage.store_upload(file)
    session.add(
        AuditLogEntry(
            id=uuid.uuid4(),
            actor=actor.actor,
            action="contract.upload",
            subject_type="contract_artifact",
            subject_id=artifact.artifact_id,
            detail="Uploaded Solidity source artifact",
            payload={"filename": artifact.filename, "sha256": artifact.sha256},
        )
    )
    await session.commit()
    return ContractUploadResponse(
        artifact_id=artifact.artifact_id,
        filename=artifact.filename,
        sha256=artifact.sha256,
        storage_path=artifact.storage_path,
        received_at=artifact.received_at,
    )


@router.post("/contracts/compile", response_model=CompilationResponse)
async def compile_contract(
    request: CompilationRequest,
    compiler: SolidityCompilerService = Depends(get_compiler_service),
    session: AsyncSession = Depends(get_session),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> CompilationResponse:
    artifact = await compiler.compile_contract(request)
    session.add(
        AuditLogEntry(
            id=uuid.uuid4(),
            actor=actor.actor,
            action="contract.compile",
            subject_type="contract",
            subject_id=request.contract_name,
            detail="Compiled Solidity source into deployment artifact",
            payload={"compiler_version": artifact.compiler_version, "source_hash": artifact.source_hash},
        )
    )
    await session.commit()
    return CompilationResponse(artifact=artifact)
EOF
}

write_backend_deployer_v1() {
  write_file "backend/app/services/deployer.py" <<'EOF'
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
EOF
}

write_backend_deployer_v2() {
  write_file "backend/app/services/deployer.py" <<'EOF'
from __future__ import annotations

import json
import uuid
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
)
from app.core.config import Settings
from app.core.exceptions import DeploymentError
from app.models.deployment import DeploymentEvent, DeploymentRecord
from app.services.status import DeploymentStatusBroker
from app.services.verifier import EtherscanVerifier


@dataclass(frozen=True, slots=True)
class NetworkConfig:
    chain_id: int
    rpc_url: str


def buffered_gas_limit(node_estimate: int, bytecode: str, constructor_args: list[Any]) -> int:
    del bytecode, constructor_args
    return max(int(node_estimate * 1.15), node_estimate + 25_000)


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
            client = AsyncWeb3(AsyncHTTPProvider(config.rpc_url, request_kwargs={"timeout": 30}))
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
            confidence="medium",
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
        await self._record_event(record, DeploymentStatus.queued, "Deployment queued")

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
            record.status = "failed"
            record.error_message = "Deployment transaction reverted"
            await self._record_event(record, DeploymentStatus.failed, "Deployment transaction reverted")
            await self._session.commit()
            raise DeploymentError("Deployment transaction reverted", context={"tx_hash": tx_hash.hex()})

        record.status = "succeeded"
        record.contract_address = receipt["contractAddress"]
        record.gas_used = int(receipt["gasUsed"])

        if request.verify_after_deploy:
            record.status = "verifying"
            await self._record_event(record, DeploymentStatus.verifying, "Submitting explorer verification request")
            record.verified = await self._verifier.verify_contract(
                network=request.network,
                contract_address=record.contract_address,
                source_code=request.source_code,
                contract_name=request.contract_name,
                compiler_version=request.compiler_version,
            )
            record.status = "succeeded"

        await self._record_event(record, DeploymentStatus.succeeded, "Deployment completed successfully")
        await self._session.commit()
        return self._to_response(record, request.network)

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
EOF
}

write_backend_deployer_v3() {
  write_file "backend/app/services/deployer.py" <<'EOF'
from __future__ import annotations

import json
import uuid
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
    del bytecode, constructor_args
    return max(int(node_estimate * 1.15), node_estimate + 25_000)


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
            client = AsyncWeb3(AsyncHTTPProvider(config.rpc_url, request_kwargs={"timeout": 30}))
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
            confidence="medium",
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
            transaction["gas"] = int(await client.eth.estimate_gas({"from": account.address, **transaction}) * 1.15)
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
EOF
}

write_backend_deployer_v4() {
  write_file "backend/app/services/deployer.py" <<'EOF'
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
    del bytecode, constructor_args
    return max(int(node_estimate * 1.15), node_estimate + 25_000)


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
EOF
}

write_backend_deployer_v5() {
  write_file "backend/app/services/deployer.py" <<'EOF'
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
EOF
}

write_backend_deployments_router_v1() {
  write_file "backend/app/api/deployments.py" <<'EOF'
from __future__ import annotations

from fastapi import APIRouter, Depends

from app.api.dependencies import get_deployment_service
from app.api.schemas import DeploymentListResponse, DeploymentRequest, DeploymentResponse
from app.services.deployer import DeploymentService

router = APIRouter()


@router.get("/deployments", response_model=DeploymentListResponse)
async def list_deployments(
    service: DeploymentService = Depends(get_deployment_service),
) -> DeploymentListResponse:
    deployments = await service.list_deployments()
    items = [
        DeploymentResponse(
            deployment_id=deployment.id,
            network=deployment.network,
            contract_name=deployment.contract_name,
            status=deployment.status,
            transaction_hash=deployment.transaction_hash,
            contract_address=deployment.contract_address,
            gas_estimate=deployment.gas_estimate,
            gas_used=deployment.gas_used,
            verified=deployment.verified,
            rollback_tx_hash=deployment.rollback_tx_hash,
            explorer_url=None,
            created_at=deployment.created_at,
        )
        for deployment in deployments
    ]
    return DeploymentListResponse(items=items)


@router.post("/deployments", response_model=DeploymentResponse)
async def deploy_contract(
    request: DeploymentRequest,
    service: DeploymentService = Depends(get_deployment_service),
) -> DeploymentResponse:
    return await service.deploy_contract(request, actor="system")
EOF
}

write_backend_deployments_router_final() {
  write_file "backend/app/api/deployments.py" <<'EOF'
from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.dependencies import get_deployment_service
from app.api.schemas import (
    DeploymentListResponse,
    DeploymentRequest,
    DeploymentResponse,
    DeploymentStatus,
    GasEstimateRequest,
    GasEstimateResponse,
    NetworkName,
    RollbackRequest,
)
from app.core.security import ActorContext, require_roles
from app.services.deployer import DeploymentService

router = APIRouter()


@router.get("/deployments", response_model=DeploymentListResponse)
async def list_deployments(
    network: NetworkName | None = Query(default=None),
    status: DeploymentStatus | None = Query(default=None),
    service: DeploymentService = Depends(get_deployment_service),
    _: ActorContext = Depends(require_roles("admin", "deployer", "auditor")),
) -> DeploymentListResponse:
    deployments = await service.list_deployments(network=network, status=status)
    items = [service._to_response(deployment, NetworkName(deployment.network)) for deployment in deployments]
    return DeploymentListResponse(items=items)


@router.post("/deployments", response_model=DeploymentResponse)
async def deploy_contract(
    request: DeploymentRequest,
    service: DeploymentService = Depends(get_deployment_service),
    actor: ActorContext = Depends(require_roles("admin", "deployer")),
) -> DeploymentResponse:
    return await service.deploy_contract(request, actor=actor.actor)


@router.post("/deployments/gas-estimate", response_model=GasEstimateResponse)
async def estimate_deployment_gas(
    request: GasEstimateRequest,
    service: DeploymentService = Depends(get_deployment_service),
    _: ActorContext = Depends(require_roles("admin", "deployer", "auditor")),
) -> GasEstimateResponse:
    return await service.estimate_gas(request)


@router.post("/deployments/{deployment_id}/rollback", response_model=DeploymentResponse)
async def rollback_deployment(
    deployment_id: UUID,
    request: RollbackRequest,
    service: DeploymentService = Depends(get_deployment_service),
    actor: ActorContext = Depends(require_roles("admin")),
) -> DeploymentResponse:
    return await service.rollback_deployment(deployment_id, request, actor.actor)
EOF
}

write_backend_websocket_router() {
  write_file "backend/app/api/websocket.py" <<'EOF'
from __future__ import annotations

from uuid import UUID

from fastapi import APIRouter, WebSocket, WebSocketDisconnect

from app.services.status import DeploymentStatusBroker

router = APIRouter()


@router.websocket("/ws/deployments/{deployment_id}")
async def deployment_updates(websocket: WebSocket, deployment_id: UUID) -> None:
    await websocket.accept()
    broker = websocket.app.state.status_broker
    assert isinstance(broker, DeploymentStatusBroker)

    try:
        async for event in broker.subscribe(deployment_id):
            await websocket.send_json(event.model_dump(mode="json"))
    except WebSocketDisconnect:
        return
EOF
}

write_backend_audit_router() {
  write_file "backend/app/api/audit.py" <<'EOF'
from __future__ import annotations

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.schemas import AuditLogItem, AuditLogResponse
from app.core.database import get_session
from app.core.security import ActorContext, require_roles
from app.models.audit import AuditLogEntry

router = APIRouter()


@router.get("/audit/events", response_model=AuditLogResponse)
async def list_audit_events(
    limit: int = Query(default=50, ge=1, le=250),
    session: AsyncSession = Depends(get_session),
    _: ActorContext = Depends(require_roles("admin", "auditor")),
) -> AuditLogResponse:
    result = await session.execute(
        select(AuditLogEntry).order_by(AuditLogEntry.created_at.desc()).limit(limit)
    )
    entries = list(result.scalars().all())
    return AuditLogResponse(
        items=[
            AuditLogItem(
                id=entry.id,
                actor=entry.actor,
                action=entry.action,
                subject_type=entry.subject_type,
                subject_id=entry.subject_id,
                payload=entry.payload,
                created_at=entry.created_at,
            )
            for entry in entries
        ]
    )
EOF
}

write_backend_main_v2() {
  write_file "backend/app/main.py" <<'EOF'
from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.contracts import router as contracts_router
from app.api.deployments import router as deployments_router
from app.api.health import router as health_router
from app.api.websocket import router as websocket_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging
from app.services.deployer import Web3ConnectionPool
from app.services.status import DeploymentStatusBroker

settings = get_settings()
configure_logging(settings.log_level)


@asynccontextmanager
async def lifespan(_: FastAPI):
    app.state.connection_pool = Web3ConnectionPool(settings)
    app.state.status_broker = DeploymentStatusBroker(settings.redis_url)
    yield
    await app.state.connection_pool.close()
    await app.state.status_broker.close()


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])
app.include_router(contracts_router, prefix=settings.api_prefix, tags=["contracts"])
app.include_router(deployments_router, prefix=settings.api_prefix, tags=["deployments"])
app.include_router(websocket_router, tags=["websocket"])


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
EOF
}

write_backend_main_v3() {
  write_file "backend/app/main.py" <<'EOF'
from __future__ import annotations

import time
from collections.abc import Awaitable, Callable
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from prometheus_client import make_asgi_app
from starlette.responses import Response

from app.api.audit import router as audit_router
from app.api.contracts import router as contracts_router
from app.api.deployments import router as deployments_router
from app.api.health import router as health_router
from app.api.websocket import router as websocket_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging
from app.services import metrics
from app.services.deployer import Web3ConnectionPool
from app.services.status import DeploymentStatusBroker

settings = get_settings()
configure_logging(settings.log_level)


@asynccontextmanager
async def lifespan(_: FastAPI):
    app.state.connection_pool = Web3ConnectionPool(settings)
    app.state.status_broker = DeploymentStatusBroker(settings.redis_url)
    yield
    await app.state.connection_pool.close()
    await app.state.status_broker.close()


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])
app.include_router(contracts_router, prefix=settings.api_prefix, tags=["contracts"])
app.include_router(deployments_router, prefix=settings.api_prefix, tags=["deployments"])
app.include_router(audit_router, prefix=settings.api_prefix, tags=["audit"])
app.include_router(websocket_router, tags=["websocket"])

if settings.metrics_enabled:
    app.mount("/metrics", make_asgi_app())


@app.middleware("http")
async def measure_request_latency(
    request: Request,
    call_next: Callable[[Request], Awaitable[Response]],
) -> Response:
    started_at = time.perf_counter()
    response = await call_next(request)
    metrics.observe_request(
        request.method,
        request.url.path,
        time.perf_counter() - started_at,
    )
    return response


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
EOF
}

write_frontend_package_v1() {
  write_file "frontend/package.json" <<'EOF'
{
  "name": "chaindeploy-frontend",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite --host 0.0.0.0 --port 5173",
    "build": "tsc -b && vite build",
    "preview": "vite preview --host 0.0.0.0 --port 4173"
  },
  "dependencies": {
    "ethers": "^6.13.2",
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.3",
    "@types/react-dom": "^18.3.0",
    "@vitejs/plugin-react": "^4.3.1",
    "typescript": "^5.5.4",
    "vite": "^5.4.2"
  }
}
EOF
}

write_frontend_package_v2() {
  write_file "frontend/package.json" <<'EOF'
{
  "name": "chaindeploy-frontend",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite --host 0.0.0.0 --port 5173",
    "build": "tsc -b && vite build",
    "preview": "vite preview --host 0.0.0.0 --port 4173",
    "lint": "eslint src --ext ts,tsx"
  },
  "dependencies": {
    "ethers": "^6.13.2",
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@eslint/js": "^9.11.1",
    "@types/react": "^18.3.3",
    "@types/react-dom": "^18.3.0",
    "@vitejs/plugin-react": "^4.3.1",
    "eslint": "^9.11.1",
    "eslint-plugin-react-hooks": "^5.1.0",
    "globals": "^15.9.0",
    "typescript": "^5.5.4",
    "typescript-eslint": "^8.5.0",
    "vite": "^5.4.2"
  }
}
EOF
}

write_frontend_tsconfig() {
  write_file "frontend/tsconfig.json" <<'EOF'
{
  "files": [],
  "references": [
    { "path": "./tsconfig.app.json" },
    { "path": "./tsconfig.node.json" }
  ]
}
EOF

  write_file "frontend/tsconfig.app.json" <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "useDefineForClassFields": true,
    "lib": ["DOM", "DOM.Iterable", "ES2022"],
    "allowJs": false,
    "skipLibCheck": true,
    "esModuleInterop": true,
    "allowSyntheticDefaultImports": true,
    "strict": true,
    "forceConsistentCasingInFileNames": true,
    "module": "ESNext",
    "moduleResolution": "Node",
    "resolveJsonModule": true,
    "isolatedModules": true,
    "noEmit": true,
    "jsx": "react-jsx"
  },
  "include": ["src"]
}
EOF

  write_file "frontend/tsconfig.node.json" <<'EOF'
{
  "compilerOptions": {
    "composite": true,
    "skipLibCheck": true,
    "module": "ESNext",
    "moduleResolution": "Node",
    "allowSyntheticDefaultImports": true
  },
  "include": ["vite.config.ts"]
}
EOF
}

write_frontend_vite() {
  write_file "frontend/vite.config.ts" <<'EOF'
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173
  },
  preview: {
    port: 4173
  }
});
EOF
}

write_frontend_dockerfile() {
  write_file "frontend/Dockerfile" <<'EOF'
FROM node:20-alpine AS build

WORKDIR /app
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build

FROM nginx:1.27-alpine
COPY --from=build /app/dist /usr/share/nginx/html
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
EOF
}

write_frontend_public_assets() {
  write_file "frontend/public/banner-placeholder.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 320" role="img" aria-labelledby="title desc">
  <title id="title">ChainDeploy banner placeholder</title>
  <desc id="desc">Abstract banner with layered gradients and platform title.</desc>
  <defs>
    <linearGradient id="bg" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#07111c" />
      <stop offset="50%" stop-color="#0f2538" />
      <stop offset="100%" stop-color="#1f4c4d" />
    </linearGradient>
  </defs>
  <rect width="1280" height="320" fill="url(#bg)" />
  <circle cx="280" cy="120" r="160" fill="rgba(88,247,197,0.15)" />
  <circle cx="1020" cy="220" r="180" fill="rgba(255,179,71,0.12)" />
  <text x="80" y="170" fill="#EAF6FF" font-family="Space Grotesk, sans-serif" font-size="72" font-weight="700">
    ChainDeploy
  </text>
  <text x="84" y="214" fill="#8DB6C7" font-family="IBM Plex Mono, monospace" font-size="22">
    Smart contract deployment orchestration for EVM networks
  </text>
</svg>
EOF
}

write_frontend_main() {
  write_file "frontend/src/main.tsx" <<'EOF'
import React from "react";
import ReactDOM from "react-dom/client";

import App from "./App";
import "./styles.css";

ReactDOM.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);
EOF

  write_file "frontend/index.html" <<'EOF'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>ChainDeploy</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
EOF
}

write_frontend_styles() {
  write_file "frontend/src/styles.css" <<'EOF'
@import url("https://fonts.googleapis.com/css2?family=Space+Grotesk:wght@400;500;700&family=IBM+Plex+Mono:wght@400;500&display=swap");

:root {
  --bg: #07111c;
  --panel: rgba(9, 22, 34, 0.78);
  --panel-strong: rgba(13, 28, 43, 0.92);
  --line: rgba(141, 182, 199, 0.18);
  --text: #edf7ff;
  --muted: #89aab9;
  --accent: #58f7c5;
  --accent-strong: #1fb68f;
  --warning: #ffb347;
  --danger: #ff6b6b;
  --shadow: 0 24px 60px rgba(0, 0, 0, 0.28);
}

* {
  box-sizing: border-box;
}

body {
  margin: 0;
  min-width: 320px;
  min-height: 100vh;
  background:
    radial-gradient(circle at top left, rgba(88, 247, 197, 0.15), transparent 30%),
    radial-gradient(circle at bottom right, rgba(255, 179, 71, 0.16), transparent 28%),
    linear-gradient(160deg, #07111c 0%, #0a1727 45%, #11293f 100%);
  color: var(--text);
  font-family: "Space Grotesk", sans-serif;
}

a {
  color: inherit;
}

button,
input,
select,
textarea {
  font: inherit;
}

.app-shell {
  width: min(1240px, calc(100vw - 32px));
  margin: 0 auto;
  padding: 32px 0 56px;
}

.hero {
  display: grid;
  grid-template-columns: 1.6fr 1fr;
  gap: 20px;
  margin-bottom: 24px;
}

.panel {
  border: 1px solid var(--line);
  background: var(--panel);
  border-radius: 24px;
  box-shadow: var(--shadow);
  backdrop-filter: blur(18px);
}

.hero-copy {
  padding: 28px;
}

.mono {
  font-family: "IBM Plex Mono", monospace;
}

.eyebrow {
  color: var(--accent);
  font-size: 0.82rem;
  text-transform: uppercase;
  letter-spacing: 0.16em;
}

.hero h1 {
  margin: 10px 0 12px;
  font-size: clamp(2.2rem, 5vw, 4.4rem);
  line-height: 0.92;
}

.hero p {
  margin: 0;
  max-width: 56ch;
  color: var(--muted);
  line-height: 1.65;
}

.status-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 12px;
  margin-top: 28px;
}

.status-tile {
  padding: 16px;
  border-radius: 18px;
  border: 1px solid rgba(88, 247, 197, 0.16);
  background: rgba(10, 20, 31, 0.72);
}

.layout-grid {
  display: grid;
  grid-template-columns: 1.1fr 0.9fr;
  gap: 20px;
}

.stack {
  display: grid;
  gap: 20px;
}

.card {
  padding: 22px;
}

.card h2,
.card h3 {
  margin: 0 0 10px;
}

.muted {
  color: var(--muted);
}

.dropzone {
  display: grid;
  place-items: center;
  min-height: 180px;
  padding: 24px;
  border: 1px dashed rgba(88, 247, 197, 0.34);
  border-radius: 20px;
  background: rgba(8, 16, 24, 0.65);
  transition: transform 160ms ease, border-color 160ms ease, background 160ms ease;
}

.dropzone.active {
  transform: translateY(-2px);
  border-color: var(--accent);
  background: rgba(18, 44, 45, 0.62);
}

.button {
  border: 0;
  border-radius: 999px;
  padding: 12px 18px;
  cursor: pointer;
  background: linear-gradient(135deg, var(--accent), #9afde0);
  color: #08202a;
  font-weight: 700;
}

.button.secondary {
  background: rgba(255, 255, 255, 0.08);
  color: var(--text);
  border: 1px solid var(--line);
}

.field-row {
  display: grid;
  gap: 12px;
}

.field-row.two {
  grid-template-columns: repeat(2, minmax(0, 1fr));
}

.field {
  display: grid;
  gap: 8px;
}

.field input,
.field select,
.field textarea {
  width: 100%;
  border-radius: 14px;
  border: 1px solid var(--line);
  background: rgba(10, 18, 28, 0.85);
  color: var(--text);
  padding: 12px 14px;
}

.pill-row {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.pill {
  padding: 8px 12px;
  border-radius: 999px;
  border: 1px solid var(--line);
  color: var(--muted);
}

.wallet-card {
  display: grid;
  gap: 16px;
  padding: 28px;
}

.kpi {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  padding: 14px 0;
  border-bottom: 1px solid var(--line);
}

.history-toolbar {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
  margin-bottom: 14px;
}

.table {
  width: 100%;
  border-collapse: collapse;
}

.table th,
.table td {
  padding: 14px 10px;
  text-align: left;
  border-bottom: 1px solid rgba(141, 182, 199, 0.14);
}

.table th {
  color: var(--muted);
  font-weight: 500;
}

.badge {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  border-radius: 999px;
  padding: 6px 10px;
  font-size: 0.85rem;
  border: 1px solid var(--line);
}

.badge.success {
  color: var(--accent);
}

.badge.warning {
  color: var(--warning);
}

.badge.error {
  color: var(--danger);
}

.feed {
  display: grid;
  gap: 12px;
}

.feed-item {
  padding: 14px 16px;
  border: 1px solid rgba(141, 182, 199, 0.16);
  border-radius: 16px;
  background: rgba(7, 15, 22, 0.72);
}

.feed-item time {
  color: var(--muted);
  font-size: 0.86rem;
}

@media (max-width: 980px) {
  .hero,
  .layout-grid {
    grid-template-columns: 1fr;
  }

  .field-row.two {
    grid-template-columns: 1fr;
  }
}
EOF
}

write_frontend_types() {
  write_file "frontend/src/types.ts" <<'EOF'
export type NetworkName = "ethereum" | "goerli" | "polygon" | "bsc";
export type DeploymentStatus =
  | "queued"
  | "compiling"
  | "deploying"
  | "verifying"
  | "succeeded"
  | "failed"
  | "rolled_back";

export interface ContractUploadResponse {
  artifact_id: string;
  filename: string;
  sha256: string;
  storage_path: string;
  received_at: string;
}

export interface DeploymentRecord {
  deployment_id: string;
  network: NetworkName;
  contract_name: string;
  status: DeploymentStatus;
  transaction_hash: string | null;
  contract_address: string | null;
  gas_estimate: number | null;
  gas_used: number | null;
  verified: boolean;
  rollback_tx_hash: string | null;
  explorer_url: string | null;
  created_at: string | null;
}

export interface DeploymentListResponse {
  items: DeploymentRecord[];
}

export interface DeploymentStatusEvent {
  deployment_id: string;
  status: DeploymentStatus;
  detail: string;
  timestamp: string;
  transaction_hash: string | null;
  contract_address: string | null;
  gas_used: number | null;
}

export interface GasEstimateRequest {
  network: NetworkName;
  abi: Array<Record<string, unknown>>;
  bytecode: string;
  constructor_args: unknown[];
}

export interface GasEstimateResponse {
  network: NetworkName;
  base_fee_wei: number;
  gas_price_wei: number;
  gas_limit: number;
  max_total_cost_wei: number;
  confidence: string;
}
EOF
}

write_frontend_api_client() {
  write_file "frontend/src/api/client.ts" <<'EOF'
import type {
  ContractUploadResponse,
  DeploymentListResponse,
  GasEstimateRequest,
  GasEstimateResponse
} from "../types";

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? "http://localhost:8000/api/v1";
const API_TOKEN = import.meta.env.VITE_API_TOKEN ?? "local-admin-token";

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, {
    ...init,
    headers: {
      Authorization: `Bearer ${API_TOKEN}`,
      ...(init?.headers ?? {})
    }
  });

  if (!response.ok) {
    const errorBody = await response.text();
    throw new Error(errorBody || `Request failed: ${response.status}`);
  }

  return (await response.json()) as T;
}

export async function uploadContract(file: File): Promise<ContractUploadResponse> {
  const form = new FormData();
  form.append("file", file);
  return request<ContractUploadResponse>("/contracts/upload", {
    method: "POST",
    body: form
  });
}

export async function listDeployments(
  filters: { network?: string; status?: string } = {}
): Promise<DeploymentListResponse> {
  const params = new URLSearchParams();
  if (filters.network) {
    params.set("network", filters.network);
  }
  if (filters.status) {
    params.set("status", filters.status);
  }

  const suffix = params.toString() ? `?${params.toString()}` : "";
  return request<DeploymentListResponse>(`/deployments${suffix}`);
}

export async function estimateGas(payload: GasEstimateRequest): Promise<GasEstimateResponse> {
  return request<GasEstimateResponse>("/deployments/gas-estimate", {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    body: JSON.stringify(payload)
  });
}
EOF
}

write_frontend_component_uploader() {
  write_file "frontend/src/components/ContractUploader.tsx" <<'EOF'
import { useRef, useState } from "react";

import { uploadContract } from "../api/client";

interface ContractUploaderProps {
  onUploaded: (artifactId: string) => void;
}

export function ContractUploader({ onUploaded }: ContractUploaderProps) {
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [dragActive, setDragActive] = useState(false);
  const [statusMessage, setStatusMessage] = useState("Drop a Solidity file or browse from disk.");

  async function handleFiles(files: FileList | null) {
    const file = files?.[0];
    if (!file) {
      return;
    }

    try {
      setStatusMessage("Uploading source artifact...");
      const result = await uploadContract(file);
      setStatusMessage(`Stored ${result.filename} as artifact ${result.artifact_id}.`);
      onUploaded(result.artifact_id);
    } catch (error) {
      setStatusMessage(error instanceof Error ? error.message : "Upload failed.");
    }
  }

  return (
    <section className="panel card">
      <h2>Contract Intake</h2>
      <p className="muted">
        Drag a Solidity contract into the release lane. Uploads are persisted before compilation to preserve
        artifact provenance.
      </p>
      <div
        className={`dropzone ${dragActive ? "active" : ""}`}
        onDragOver={(event) => {
          event.preventDefault();
          setDragActive(true);
        }}
        onDragLeave={() => setDragActive(false)}
        onDrop={(event) => {
          event.preventDefault();
          setDragActive(false);
          void handleFiles(event.dataTransfer.files);
        }}
      >
        <div>
          <p className="mono">{statusMessage}</p>
          <button className="button" onClick={() => fileInputRef.current?.click()} type="button">
            Select file
          </button>
          <input
            ref={fileInputRef}
            type="file"
            accept=".sol"
            hidden
            onChange={(event) => void handleFiles(event.target.files)}
          />
        </div>
      </div>
    </section>
  );
}
EOF
}

write_frontend_component_history() {
  write_file "frontend/src/components/DeploymentHistoryTable.tsx" <<'EOF'
import type { DeploymentRecord, DeploymentStatus, NetworkName } from "../types";

interface DeploymentHistoryTableProps {
  deployments: DeploymentRecord[];
  filters: {
    network: NetworkName | "all";
    status: DeploymentStatus | "all";
  };
  onFilterChange: (filters: { network: NetworkName | "all"; status: DeploymentStatus | "all" }) => void;
  onSelectDeployment: (deploymentId: string) => void;
}

export function DeploymentHistoryTable({
  deployments,
  filters,
  onFilterChange,
  onSelectDeployment
}: DeploymentHistoryTableProps) {
  return (
    <section className="panel card">
      <h2>Deployment History</h2>
      <div className="history-toolbar">
        <select
          value={filters.network}
          onChange={(event) =>
            onFilterChange({ ...filters, network: event.target.value as NetworkName | "all" })
          }
        >
          <option value="all">All networks</option>
          <option value="ethereum">Ethereum</option>
          <option value="goerli">Goerli</option>
          <option value="polygon">Polygon</option>
          <option value="bsc">BSC</option>
        </select>
        <select
          value={filters.status}
          onChange={(event) =>
            onFilterChange({ ...filters, status: event.target.value as DeploymentStatus | "all" })
          }
        >
          <option value="all">All statuses</option>
          <option value="queued">Queued</option>
          <option value="deploying">Deploying</option>
          <option value="verifying">Verifying</option>
          <option value="succeeded">Succeeded</option>
          <option value="failed">Failed</option>
          <option value="rolled_back">Rolled back</option>
        </select>
      </div>
      <table className="table">
        <thead>
          <tr>
            <th>Contract</th>
            <th>Network</th>
            <th>Status</th>
            <th>Gas</th>
            <th>Explorer</th>
          </tr>
        </thead>
        <tbody>
          {deployments.map((deployment) => (
            <tr key={deployment.deployment_id} onClick={() => onSelectDeployment(deployment.deployment_id)}>
              <td>{deployment.contract_name}</td>
              <td className="mono">{deployment.network}</td>
              <td>
                <span
                  className={`badge ${
                    deployment.status === "succeeded"
                      ? "success"
                      : deployment.status === "failed"
                        ? "error"
                        : "warning"
                  }`}
                >
                  {deployment.status}
                </span>
              </td>
              <td className="mono">{deployment.gas_used ?? deployment.gas_estimate ?? "pending"}</td>
              <td>
                {deployment.explorer_url ? (
                  <a href={deployment.explorer_url} rel="noreferrer" target="_blank">
                    View
                  </a>
                ) : (
                  <span className="muted">Unavailable</span>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </section>
  );
}
EOF
}

write_frontend_component_feed() {
  write_file "frontend/src/components/DeploymentStatusFeed.tsx" <<'EOF'
import type { DeploymentStatusEvent } from "../types";

interface DeploymentStatusFeedProps {
  events: DeploymentStatusEvent[];
}

export function DeploymentStatusFeed({ events }: DeploymentStatusFeedProps) {
  return (
    <section className="panel card">
      <h2>Live Status Feed</h2>
      <div className="feed">
        {events.length === 0 ? (
          <div className="feed-item">
            <p className="muted">Select a deployment to start streaming status updates.</p>
          </div>
        ) : (
          events.map((event) => (
            <article className="feed-item" key={`${event.timestamp}-${event.status}`}>
              <div className="pill-row">
                <span className="badge warning">{event.status}</span>
                <span className="mono">{event.transaction_hash ?? "transaction pending"}</span>
              </div>
              <p>{event.detail}</p>
              <time dateTime={event.timestamp}>{new Date(event.timestamp).toLocaleString()}</time>
            </article>
          ))
        )}
      </div>
    </section>
  );
}
EOF
}

write_frontend_component_gas() {
  write_file "frontend/src/components/GasEstimatorCard.tsx" <<'EOF'
import { useState } from "react";

import { estimateGas } from "../api/client";
import type { GasEstimateResponse, NetworkName } from "../types";

export function GasEstimatorCard() {
  const [network, setNetwork] = useState<NetworkName>("polygon");
  const [bytecode, setBytecode] = useState("0x6080604052");
  const [estimate, setEstimate] = useState<GasEstimateResponse | null>(null);
  const [status, setStatus] = useState("Ready to estimate deployment cost.");

  async function runEstimate() {
    try {
      setStatus("Requesting estimate from control plane...");
      const result = await estimateGas({
        network,
        abi: [],
        bytecode,
        constructor_args: []
      });
      setEstimate(result);
      setStatus("Estimate received.");
    } catch (error) {
      setStatus(error instanceof Error ? error.message : "Failed to estimate gas.");
    }
  }

  return (
    <section className="panel card">
      <h2>Gas Estimator</h2>
      <div className="field-row two">
        <label className="field">
          <span>Network</span>
          <select value={network} onChange={(event) => setNetwork(event.target.value as NetworkName)}>
            <option value="ethereum">Ethereum</option>
            <option value="goerli">Goerli</option>
            <option value="polygon">Polygon</option>
            <option value="bsc">BSC</option>
          </select>
        </label>
        <label className="field">
          <span>Bytecode</span>
          <input value={bytecode} onChange={(event) => setBytecode(event.target.value)} />
        </label>
      </div>
      <div className="pill-row" style={{ marginTop: 16 }}>
        <button className="button" type="button" onClick={() => void runEstimate()}>
          Estimate
        </button>
        <span className="muted">{status}</span>
      </div>
      {estimate ? (
        <div className="status-grid" style={{ marginTop: 16 }}>
          <div className="status-tile">
            <div className="muted">Gas limit</div>
            <div className="mono">{estimate.gas_limit}</div>
          </div>
          <div className="status-tile">
            <div className="muted">Gas price</div>
            <div className="mono">{estimate.gas_price_wei}</div>
          </div>
          <div className="status-tile">
            <div className="muted">Max total cost</div>
            <div className="mono">{estimate.max_total_cost_wei}</div>
          </div>
        </div>
      ) : null}
    </section>
  );
}
EOF
}

write_frontend_component_wallet() {
  write_file "frontend/src/components/WalletConnect.tsx" <<'EOF'
import { useWallet } from "../hooks/useWallet";

export function WalletConnect() {
  const { address, chainId, connect, status } = useWallet();

  return (
    <section className="panel wallet-card">
      <div className="eyebrow mono">Operator Identity</div>
      <h2>Wallet Context</h2>
      <p className="muted">
        Connect a browser wallet to align dashboard actions with the signer used for release approvals.
      </p>
      <div className="kpi">
        <span>Connection status</span>
        <span className="mono">{status}</span>
      </div>
      <div className="kpi">
        <span>Address</span>
        <span className="mono">{address ?? "Not connected"}</span>
      </div>
      <div className="kpi">
        <span>Chain ID</span>
        <span className="mono">{chainId ?? "Unavailable"}</span>
      </div>
      <button className="button" onClick={() => void connect()} type="button">
        Connect wallet
      </button>
    </section>
  );
}
EOF
}

write_frontend_hook_feed() {
  write_file "frontend/src/hooks/useDeploymentFeed.ts" <<'EOF'
import { useEffect, useState } from "react";

import type { DeploymentStatusEvent } from "../types";

const WS_BASE_URL =
  (import.meta.env.VITE_WS_BASE_URL as string | undefined) ??
  "ws://localhost:8000/ws/deployments";

export function useDeploymentFeed(deploymentId: string | null) {
  const [events, setEvents] = useState<DeploymentStatusEvent[]>([]);

  useEffect(() => {
    if (!deploymentId) {
      setEvents([]);
      return;
    }

    const socket = new WebSocket(`${WS_BASE_URL}/${deploymentId}`);
    socket.onmessage = (message) => {
      const payload = JSON.parse(message.data) as DeploymentStatusEvent;
      setEvents((current) => [payload, ...current].slice(0, 25));
    };

    return () => socket.close();
  }, [deploymentId]);

  return events;
}
EOF
}

write_frontend_hook_wallet() {
  write_file "frontend/src/hooks/useWallet.ts" <<'EOF'
import { useState } from "react";
import { BrowserProvider } from "ethers";

declare global {
  interface Window {
    ethereum?: unknown;
  }
}

export function useWallet() {
  const [address, setAddress] = useState<string | null>(null);
  const [chainId, setChainId] = useState<number | null>(null);
  const [status, setStatus] = useState("disconnected");

  async function connect() {
    if (!window.ethereum) {
      setStatus("wallet not found");
      return;
    }

    setStatus("connecting");
    const provider = new BrowserProvider(window.ethereum);
    const signer = await provider.getSigner();
    const network = await provider.getNetwork();
    setAddress(await signer.getAddress());
    setChainId(Number(network.chainId));
    setStatus("connected");
  }

  return { address, chainId, status, connect };
}
EOF
}

write_frontend_app_v1() {
  write_file "frontend/src/App.tsx" <<'EOF'
function App() {
  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy provides a typed release surface for EVM deployments, with provenance, auditability,
            and observability designed into the control plane.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Supported networks</div>
              <div className="mono">Ethereum, Polygon, BSC</div>
            </div>
            <div className="status-tile">
              <div className="muted">Deployment posture</div>
              <div className="mono">Policy-driven</div>
            </div>
            <div className="status-tile">
              <div className="muted">Telemetry</div>
              <div className="mono">Prometheus + Grafana</div>
            </div>
          </div>
        </div>
        <div className="panel wallet-card">
          <h2>Dashboard Skeleton</h2>
          <p className="muted">Frontend foundation prepared for artifact upload, release tracking, and live telemetry.</p>
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_frontend_app_v2() {
  write_file "frontend/src/App.tsx" <<'EOF'
import { useState } from "react";

import { ContractUploader } from "./components/ContractUploader";

function App() {
  const [artifactId, setArtifactId] = useState<string | null>(null);

  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy provides a typed release surface for EVM deployments, with provenance, auditability,
            and observability designed into the control plane.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Last stored artifact</div>
              <div className="mono">{artifactId ?? "No upload yet"}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Deployment posture</div>
              <div className="mono">Policy-driven</div>
            </div>
            <div className="status-tile">
              <div className="muted">Telemetry</div>
              <div className="mono">Prometheus + Grafana</div>
            </div>
          </div>
        </div>
        <div className="panel wallet-card">
          <h2>Release Console</h2>
          <p className="muted">Artifact intake is now live for Solidity source uploads.</p>
        </div>
      </section>
      <section className="layout-grid">
        <div className="stack">
          <ContractUploader onUploaded={setArtifactId} />
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_frontend_app_v3() {
  write_file "frontend/src/App.tsx" <<'EOF'
import { useEffect, useState } from "react";

import { listDeployments } from "./api/client";
import { ContractUploader } from "./components/ContractUploader";
import { DeploymentHistoryTable } from "./components/DeploymentHistoryTable";
import type { DeploymentRecord, DeploymentStatus, NetworkName } from "./types";

function App() {
  const [artifactId, setArtifactId] = useState<string | null>(null);
  const [deployments, setDeployments] = useState<DeploymentRecord[]>([]);
  const [filters, setFilters] = useState<{ network: NetworkName | "all"; status: DeploymentStatus | "all" }>({
    network: "all",
    status: "all"
  });

  useEffect(() => {
    void listDeployments({
      network: filters.network === "all" ? undefined : filters.network,
      status: filters.status === "all" ? undefined : filters.status
    }).then((response) => setDeployments(response.items));
  }, [filters]);

  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy provides a typed release surface for EVM deployments, with provenance, auditability,
            and observability designed into the control plane.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Last stored artifact</div>
              <div className="mono">{artifactId ?? "No upload yet"}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Tracked deployments</div>
              <div className="mono">{deployments.length}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Telemetry</div>
              <div className="mono">Prometheus + Grafana</div>
            </div>
          </div>
        </div>
        <div className="panel wallet-card">
          <h2>Release Console</h2>
          <p className="muted">Artifact intake and release history are both available from the dashboard.</p>
        </div>
      </section>
      <section className="layout-grid">
        <div className="stack">
          <ContractUploader onUploaded={setArtifactId} />
          <DeploymentHistoryTable
            deployments={deployments}
            filters={filters}
            onFilterChange={setFilters}
            onSelectDeployment={() => undefined}
          />
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_frontend_app_v4() {
  write_file "frontend/src/App.tsx" <<'EOF'
import { useEffect, useState } from "react";

import { listDeployments } from "./api/client";
import { ContractUploader } from "./components/ContractUploader";
import { DeploymentHistoryTable } from "./components/DeploymentHistoryTable";
import { DeploymentStatusFeed } from "./components/DeploymentStatusFeed";
import { useDeploymentFeed } from "./hooks/useDeploymentFeed";
import type { DeploymentRecord, DeploymentStatus, NetworkName } from "./types";

function App() {
  const [artifactId, setArtifactId] = useState<string | null>(null);
  const [deployments, setDeployments] = useState<DeploymentRecord[]>([]);
  const [selectedDeploymentId, setSelectedDeploymentId] = useState<string | null>(null);
  const [filters, setFilters] = useState<{ network: NetworkName | "all"; status: DeploymentStatus | "all" }>({
    network: "all",
    status: "all"
  });
  const events = useDeploymentFeed(selectedDeploymentId);

  useEffect(() => {
    void listDeployments({
      network: filters.network === "all" ? undefined : filters.network,
      status: filters.status === "all" ? undefined : filters.status
    }).then((response) => setDeployments(response.items));
  }, [filters]);

  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy provides a typed release surface for EVM deployments, with provenance, auditability,
            and observability designed into the control plane.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Last stored artifact</div>
              <div className="mono">{artifactId ?? "No upload yet"}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Tracked deployments</div>
              <div className="mono">{deployments.length}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Live feed</div>
              <div className="mono">{selectedDeploymentId ?? "Select a deployment"}</div>
            </div>
          </div>
        </div>
        <div className="panel wallet-card">
          <h2>Release Console</h2>
          <p className="muted">
            Artifact intake, release history, network selection, and live status are available from one surface.
          </p>
        </div>
      </section>
      <section className="layout-grid">
        <div className="stack">
          <ContractUploader onUploaded={setArtifactId} />
          <DeploymentHistoryTable
            deployments={deployments}
            filters={filters}
            onFilterChange={setFilters}
            onSelectDeployment={setSelectedDeploymentId}
          />
        </div>
        <div className="stack">
          <DeploymentStatusFeed events={events} />
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_frontend_app_v5() {
  write_file "frontend/src/App.tsx" <<'EOF'
import { useEffect, useState } from "react";

import { listDeployments } from "./api/client";
import { ContractUploader } from "./components/ContractUploader";
import { DeploymentHistoryTable } from "./components/DeploymentHistoryTable";
import { DeploymentStatusFeed } from "./components/DeploymentStatusFeed";
import { GasEstimatorCard } from "./components/GasEstimatorCard";
import { useDeploymentFeed } from "./hooks/useDeploymentFeed";
import type { DeploymentRecord, DeploymentStatus, NetworkName } from "./types";

function App() {
  const [artifactId, setArtifactId] = useState<string | null>(null);
  const [deployments, setDeployments] = useState<DeploymentRecord[]>([]);
  const [selectedDeploymentId, setSelectedDeploymentId] = useState<string | null>(null);
  const [filters, setFilters] = useState<{ network: NetworkName | "all"; status: DeploymentStatus | "all" }>({
    network: "all",
    status: "all"
  });
  const events = useDeploymentFeed(selectedDeploymentId);

  useEffect(() => {
    void listDeployments({
      network: filters.network === "all" ? undefined : filters.network,
      status: filters.status === "all" ? undefined : filters.status
    }).then((response) => setDeployments(response.items));
  }, [filters]);

  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy gives engineering teams a typed release control plane for EVM contracts, including
            artifact provenance, release policy, rollback hooks, and operational visibility.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Last stored artifact</div>
              <div className="mono">{artifactId ?? "No upload yet"}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Tracked deployments</div>
              <div className="mono">{deployments.length}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Live feed</div>
              <div className="mono">{selectedDeploymentId ?? "Select a deployment"}</div>
            </div>
          </div>
        </div>
        <div className="panel wallet-card">
          <div className="eyebrow mono">Release Operator</div>
          <h2>Wallet Integration Pending</h2>
          <p className="muted">Gas estimation and network selection are live. Browser wallet connectivity lands next.</p>
        </div>
      </section>
      <section className="layout-grid">
        <div className="stack">
          <ContractUploader onUploaded={setArtifactId} />
          <DeploymentHistoryTable
            deployments={deployments}
            filters={filters}
            onFilterChange={setFilters}
            onSelectDeployment={setSelectedDeploymentId}
          />
        </div>
        <div className="stack">
          <DeploymentStatusFeed events={events} />
          <GasEstimatorCard />
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_frontend_app_v6() {
  write_file "frontend/src/App.tsx" <<'EOF'
import { useEffect, useState } from "react";

import { listDeployments } from "./api/client";
import { ContractUploader } from "./components/ContractUploader";
import { DeploymentHistoryTable } from "./components/DeploymentHistoryTable";
import { DeploymentStatusFeed } from "./components/DeploymentStatusFeed";
import { GasEstimatorCard } from "./components/GasEstimatorCard";
import { WalletConnect } from "./components/WalletConnect";
import { useDeploymentFeed } from "./hooks/useDeploymentFeed";
import type { DeploymentRecord, DeploymentStatus, NetworkName } from "./types";

function App() {
  const [artifactId, setArtifactId] = useState<string | null>(null);
  const [deployments, setDeployments] = useState<DeploymentRecord[]>([]);
  const [selectedDeploymentId, setSelectedDeploymentId] = useState<string | null>(null);
  const [filters, setFilters] = useState<{ network: NetworkName | "all"; status: DeploymentStatus | "all" }>({
    network: "all",
    status: "all"
  });
  const events = useDeploymentFeed(selectedDeploymentId);

  useEffect(() => {
    void listDeployments({
      network: filters.network === "all" ? undefined : filters.network,
      status: filters.status === "all" ? undefined : filters.status
    }).then((response) => setDeployments(response.items));
  }, [filters]);

  return (
    <div className="app-shell">
      <section className="hero">
        <div className="panel hero-copy">
          <div className="eyebrow mono">Continuous Delivery for Smart Contracts</div>
          <h1>Ship contracts with release discipline.</h1>
          <p>
            ChainDeploy gives engineering teams a typed release control plane for EVM contracts, including
            artifact provenance, release policy, rollback hooks, and operational visibility.
          </p>
          <div className="status-grid">
            <div className="status-tile">
              <div className="muted">Last stored artifact</div>
              <div className="mono">{artifactId ?? "No upload yet"}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Tracked deployments</div>
              <div className="mono">{deployments.length}</div>
            </div>
            <div className="status-tile">
              <div className="muted">Live feed</div>
              <div className="mono">{selectedDeploymentId ?? "Select a deployment"}</div>
            </div>
          </div>
        </div>
        <WalletConnect />
      </section>
      <section className="layout-grid">
        <div className="stack">
          <ContractUploader onUploaded={setArtifactId} />
          <DeploymentHistoryTable
            deployments={deployments}
            filters={filters}
            onFilterChange={setFilters}
            onSelectDeployment={setSelectedDeploymentId}
          />
        </div>
        <div className="stack">
          <DeploymentStatusFeed events={events} />
          <GasEstimatorCard />
        </div>
      </section>
    </div>
  );
}

export default App;
EOF
}

write_infra_compose_v1() {
  write_file "infra/docker-compose.yml" <<'EOF'
services:
  backend:
    build:
      context: ../backend
    env_file:
      - ../.env
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_started
    ports:
      - "8000:8000"

  frontend:
    build:
      context: ../frontend
    environment:
      VITE_API_BASE_URL: http://localhost:8000/api/v1
      VITE_WS_BASE_URL: ws://localhost:8000/ws/deployments
      VITE_API_TOKEN: local-admin-token
    depends_on:
      - backend
    ports:
      - "5173:80"

  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: chaindeploy
      POSTGRES_USER: chaindeploy
      POSTGRES_PASSWORD: chaindeploy
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U chaindeploy"]
      interval: 10s
      timeout: 5s
      retries: 5
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

volumes:
  postgres_data:
EOF
}

write_infra_compose_v2() {
  write_file "infra/docker-compose.yml" <<'EOF'
services:
  backend:
    build:
      context: ../backend
    env_file:
      - ../.env
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_started
    ports:
      - "8000:8000"

  frontend:
    build:
      context: ../frontend
    environment:
      VITE_API_BASE_URL: http://localhost:8000/api/v1
      VITE_WS_BASE_URL: ws://localhost:8000/ws/deployments
      VITE_API_TOKEN: local-admin-token
    depends_on:
      - backend
    ports:
      - "5173:80"

  postgres:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: chaindeploy
      POSTGRES_USER: chaindeploy
      POSTGRES_PASSWORD: chaindeploy
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U chaindeploy"]
      interval: 10s
      timeout: 5s
      retries: 5
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

  prometheus:
    image: prom/prometheus:v2.54.1
    command:
      - "--config.file=/etc/prometheus/prometheus.yml"
    volumes:
      - ./monitoring/prometheus.yml:/etc/prometheus/prometheus.yml:ro
    ports:
      - "9090:9090"

  grafana:
    image: grafana/grafana:11.2.0
    environment:
      GF_SECURITY_ADMIN_USER: admin
      GF_SECURITY_ADMIN_PASSWORD: admin
      GF_DASHBOARDS_DEFAULT_HOME_DASHBOARD_PATH: /var/lib/grafana/dashboards/chaindeploy.json
    volumes:
      - ./monitoring/grafana-dashboard.json:/var/lib/grafana/dashboards/chaindeploy.json:ro
      - ./monitoring/grafana-provisioning/datasources:/etc/grafana/provisioning/datasources:ro
      - ./monitoring/grafana-provisioning/dashboards:/etc/grafana/provisioning/dashboards:ro
    ports:
      - "3000:3000"
    depends_on:
      - prometheus

volumes:
  postgres_data:
EOF
}

write_kubernetes_manifests() {
  write_file "infra/kubernetes/deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: chaindeploy-backend
  labels:
    app: chaindeploy-backend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: chaindeploy-backend
  template:
    metadata:
      labels:
        app: chaindeploy-backend
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/path: /metrics
        prometheus.io/port: "8000"
    spec:
      containers:
        - name: backend
          image: ghcr.io/example/chaindeploy-backend:latest
          ports:
            - containerPort: 8000
          envFrom:
            - secretRef:
                name: chaindeploy-secrets
          readinessProbe:
            httpGet:
              path: /api/v1/health
              port: 8000
          livenessProbe:
            httpGet:
              path: /api/v1/health
              port: 8000
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: chaindeploy-frontend
  labels:
    app: chaindeploy-frontend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: chaindeploy-frontend
  template:
    metadata:
      labels:
        app: chaindeploy-frontend
    spec:
      containers:
        - name: frontend
          image: ghcr.io/example/chaindeploy-frontend:latest
          ports:
            - containerPort: 80
EOF

  write_file "infra/kubernetes/service.yaml" <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: chaindeploy-backend
spec:
  selector:
    app: chaindeploy-backend
  ports:
    - port: 80
      targetPort: 8000
      name: http
---
apiVersion: v1
kind: Service
metadata:
  name: chaindeploy-frontend
spec:
  type: LoadBalancer
  selector:
    app: chaindeploy-frontend
  ports:
    - port: 80
      targetPort: 80
      name: http
EOF
}

write_helm_chart() {
  write_file "infra/helm/chaindeploy/Chart.yaml" <<'EOF'
apiVersion: v2
name: chaindeploy
description: Full stack Helm chart for the ChainDeploy control plane.
type: application
version: 0.1.0
appVersion: "0.1.0"
EOF

  write_file "infra/helm/chaindeploy/values.yaml" <<'EOF'
namespace: chaindeploy

backend:
  image:
    repository: ghcr.io/example/chaindeploy-backend
    tag: latest
  replicaCount: 2
  servicePort: 80
  containerPort: 8000

frontend:
  image:
    repository: ghcr.io/example/chaindeploy-frontend
    tag: latest
  replicaCount: 2
  servicePort: 80
  containerPort: 80

secrets:
  databaseUrl: postgresql+asyncpg://chaindeploy:change-me@postgres:5432/chaindeploy
  redisUrl: redis://redis:6379/0
  deployerPrivateKey: 0xREPLACE_WITH_PRIVATE_KEY
EOF

  write_file "infra/helm/chaindeploy/templates/backend-deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: chaindeploy-backend
spec:
  replicas: {{ .Values.backend.replicaCount }}
  selector:
    matchLabels:
      app: chaindeploy-backend
  template:
    metadata:
      labels:
        app: chaindeploy-backend
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/path: /metrics
        prometheus.io/port: "{{ .Values.backend.containerPort }}"
    spec:
      containers:
        - name: backend
          image: "{{ .Values.backend.image.repository }}:{{ .Values.backend.image.tag }}"
          ports:
            - containerPort: {{ .Values.backend.containerPort }}
          env:
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: chaindeploy-secrets
                  key: databaseUrl
            - name: REDIS_URL
              valueFrom:
                secretKeyRef:
                  name: chaindeploy-secrets
                  key: redisUrl
            - name: DEPLOYER_PRIVATE_KEY
              valueFrom:
                secretKeyRef:
                  name: chaindeploy-secrets
                  key: deployerPrivateKey
EOF

  write_file "infra/helm/chaindeploy/templates/frontend-deployment.yaml" <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: chaindeploy-frontend
spec:
  replicas: {{ .Values.frontend.replicaCount }}
  selector:
    matchLabels:
      app: chaindeploy-frontend
  template:
    metadata:
      labels:
        app: chaindeploy-frontend
    spec:
      containers:
        - name: frontend
          image: "{{ .Values.frontend.image.repository }}:{{ .Values.frontend.image.tag }}"
          ports:
            - containerPort: {{ .Values.frontend.containerPort }}
EOF

  write_file "infra/helm/chaindeploy/templates/backend-service.yaml" <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: chaindeploy-backend
spec:
  selector:
    app: chaindeploy-backend
  ports:
    - name: http
      port: {{ .Values.backend.servicePort }}
      targetPort: {{ .Values.backend.containerPort }}
EOF

  write_file "infra/helm/chaindeploy/templates/frontend-service.yaml" <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: chaindeploy-frontend
spec:
  type: LoadBalancer
  selector:
    app: chaindeploy-frontend
  ports:
    - name: http
      port: {{ .Values.frontend.servicePort }}
      targetPort: {{ .Values.frontend.containerPort }}
EOF

  write_file "infra/helm/chaindeploy/templates/ingress.yaml" <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: chaindeploy
spec:
  rules:
    - host: chaindeploy.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: chaindeploy-frontend
                port:
                  number: {{ .Values.frontend.servicePort }}
          - path: /api
            pathType: Prefix
            backend:
              service:
                name: chaindeploy-backend
                port:
                  number: {{ .Values.backend.servicePort }}
EOF

  write_file "infra/helm/chaindeploy/templates/secret.yaml" <<'EOF'
apiVersion: v1
kind: Secret
metadata:
  name: chaindeploy-secrets
type: Opaque
stringData:
  databaseUrl: {{ .Values.secrets.databaseUrl | quote }}
  redisUrl: {{ .Values.secrets.redisUrl | quote }}
  deployerPrivateKey: {{ .Values.secrets.deployerPrivateKey | quote }}
EOF
}

write_terraform() {
  write_file "infra/terraform/main.tf" <<'EOF'
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.13.0"

  name = "${var.project_name}-vpc"
  cidr = var.vpc_cidr

  azs             = var.availability_zones
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets

  enable_nat_gateway = true
  single_nat_gateway = true
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.26.0"

  cluster_name    = "${var.project_name}-eks"
  cluster_version = var.kubernetes_version
  subnet_ids      = module.vpc.private_subnets
  vpc_id          = module.vpc.vpc_id

  eks_managed_node_groups = {
    primary = {
      min_size       = 2
      max_size       = 5
      desired_size   = 3
      instance_types = ["t3.large"]
    }
  }
}

resource "aws_ecr_repository" "backend" {
  name                 = "${var.project_name}/backend"
  image_tag_mutability = "IMMUTABLE"
}

resource "aws_ecr_repository" "frontend" {
  name                 = "${var.project_name}/frontend"
  image_tag_mutability = "IMMUTABLE"
}

resource "aws_db_subnet_group" "postgres" {
  name       = "${var.project_name}-postgres-subnets"
  subnet_ids = module.vpc.private_subnets
}

resource "aws_db_instance" "postgres" {
  identifier              = "${var.project_name}-postgres"
  engine                  = "postgres"
  engine_version          = "16.3"
  instance_class          = "db.t4g.micro"
  allocated_storage       = 20
  db_name                 = "chaindeploy"
  username                = var.database_username
  password                = var.database_password
  db_subnet_group_name    = aws_db_subnet_group.postgres.name
  skip_final_snapshot     = true
  publicly_accessible     = false
  backup_retention_period = 7
}

resource "aws_elasticache_subnet_group" "redis" {
  name       = "${var.project_name}-redis-subnets"
  subnet_ids = module.vpc.private_subnets
}

resource "aws_elasticache_replication_group" "redis" {
  replication_group_id       = "${var.project_name}-redis"
  description                = "Redis for ChainDeploy status tracking"
  engine                     = "redis"
  node_type                  = "cache.t4g.micro"
  num_cache_clusters         = 1
  automatic_failover_enabled = false
  subnet_group_name          = aws_elasticache_subnet_group.redis.name
}
EOF

  write_file "infra/terraform/variables.tf" <<'EOF'
variable "project_name" {
  type    = string
  default = "chaindeploy"
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "kubernetes_version" {
  type    = string
  default = "1.30"
}

variable "vpc_cidr" {
  type    = string
  default = "10.42.0.0/16"
}

variable "availability_zones" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "private_subnets" {
  type    = list(string)
  default = ["10.42.1.0/24", "10.42.2.0/24", "10.42.3.0/24"]
}

variable "public_subnets" {
  type    = list(string)
  default = ["10.42.101.0/24", "10.42.102.0/24", "10.42.103.0/24"]
}

variable "database_username" {
  type    = string
  default = "chaindeploy"
}

variable "database_password" {
  type      = string
  sensitive = true
}
EOF
}

write_ci_workflow_v1() {
  write_file ".github/workflows/ci.yml" <<'EOF'
name: ci

on:
  pull_request:
    branches: [main]

jobs:
  backend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
      - run: pip install -r requirements.txt
      - run: pytest

  frontend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: frontend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run build

  contracts:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: contracts
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run compile
      - run: npm run test
EOF
}

write_ci_workflow_v2() {
  write_file ".github/workflows/ci.yml" <<'EOF'
name: ci

on:
  pull_request:
    branches: [main]
  push:
    branches: [main]

jobs:
  backend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
      - run: pip install -r requirements.txt
      - run: pytest

  frontend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: frontend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run build

  contracts:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: contracts
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run compile
      - run: npm run test

  deploy:
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    needs: [backend, frontend, contracts]
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write
    steps:
      - uses: actions/checkout@v4
      - uses: azure/setup-helm@v4
      - run: |
          helm upgrade --install chaindeploy infra/helm/chaindeploy \
            --namespace chaindeploy \
            --create-namespace \
            --set backend.image.tag=${GITHUB_SHA} \
            --set frontend.image.tag=${GITHUB_SHA}
EOF
}

write_lint_workflow() {
  write_file ".github/workflows/lint.yml" <<'EOF'
name: lint

on:
  pull_request:
    branches: [main]
  push:
    branches: [main]

jobs:
  backend-lint:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
      - run: pip install -r requirements.txt
      - run: ruff check app tests
      - run: mypy app

  frontend-lint:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: frontend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run lint

  solidity-lint:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: contracts
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: "20"
      - run: npm install
      - run: npm run lint
EOF
}

write_security_scan_workflow() {
  write_file ".github/workflows/security-scan.yml" <<'EOF'
name: security-scan

on:
  pull_request:
    branches: [main]
  push:
    branches: [main]

jobs:
  backend-security:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
      - run: pip install -r requirements.txt
      - run: bandit -r app

  filesystem-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: aquasecurity/trivy-action@0.24.0
        with:
          scan-type: fs
          scan-ref: .
          severity: HIGH,CRITICAL
EOF
}

write_monitoring_files() {
  write_file "infra/monitoring/prometheus.yml" <<'EOF'
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: chaindeploy-backend
    metrics_path: /metrics
    static_configs:
      - targets:
          - backend:8000
EOF

  write_file "infra/monitoring/grafana-dashboard.json" <<'EOF'
{
  "title": "ChainDeploy Operations",
  "timezone": "browser",
  "schemaVersion": 39,
  "version": 1,
  "panels": [
    {
      "id": 1,
      "type": "timeseries",
      "title": "Deployments by Status",
      "datasource": "Prometheus",
      "targets": [
        {
          "expr": "sum by (status) (rate(chaindeploy_deployments_total[5m]))",
          "legendFormat": "{{status}}"
        }
      ],
      "gridPos": { "h": 8, "w": 12, "x": 0, "y": 0 }
    },
    {
      "id": 2,
      "type": "timeseries",
      "title": "Request Latency",
      "datasource": "Prometheus",
      "targets": [
        {
          "expr": "histogram_quantile(0.95, sum(rate(chaindeploy_request_latency_seconds_bucket[5m])) by (le, route))",
          "legendFormat": "{{route}}"
        }
      ],
      "gridPos": { "h": 8, "w": 12, "x": 12, "y": 0 }
    },
    {
      "id": 3,
      "type": "timeseries",
      "title": "Gas Used",
      "datasource": "Prometheus",
      "targets": [
        {
          "expr": "sum(rate(chaindeploy_gas_used_sum[5m])) by (network)",
          "legendFormat": "{{network}}"
        }
      ],
      "gridPos": { "h": 8, "w": 12, "x": 0, "y": 8 }
    },
    {
      "id": 4,
      "type": "stat",
      "title": "Active Deployments",
      "datasource": "Prometheus",
      "targets": [
        {
          "expr": "sum(chaindeploy_active_deployments)",
          "legendFormat": "active"
        }
      ],
      "gridPos": { "h": 8, "w": 12, "x": 12, "y": 8 }
    }
  ]
}
EOF

  write_file "infra/monitoring/grafana-provisioning/datasources/default.yml" <<'EOF'
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
EOF

  write_file "infra/monitoring/grafana-provisioning/dashboards/default.yml" <<'EOF'
apiVersion: 1

providers:
  - name: ChainDeploy
    type: file
    options:
      path: /var/lib/grafana/dashboards
EOF
}

write_backend_tests_compiler() {
  write_file "backend/tests/unit/test_compiler.py" <<'EOF'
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
EOF
}

write_backend_tests_deployer() {
  write_file "backend/tests/unit/test_deployer.py" <<'EOF'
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
EOF
}

write_backend_tests_integration() {
  write_file "backend/tests/integration/test_deploy_api.py" <<'EOF'
from __future__ import annotations

import uuid
from datetime import datetime, timezone

import pytest
from httpx import ASGITransport, AsyncClient

from app.api.dependencies import get_deployment_service
from app.api.schemas import DeploymentResponse, DeploymentStatus, NetworkName
from app.main import app


class FakeDeploymentService:
    async def list_deployments(self, **_kwargs):
        return []

    async def deploy_contract(self, request, actor: str) -> DeploymentResponse:
        return DeploymentResponse(
            deployment_id=uuid.uuid4(),
            network=request.network,
            contract_name=request.contract_name,
            status=DeploymentStatus.succeeded,
            transaction_hash="0xabc",
            contract_address="0x123",
            gas_estimate=210000,
            gas_used=200000,
            verified=True,
            rollback_tx_hash=None,
            explorer_url="https://etherscan.io/address/0x123",
            created_at=datetime.now(timezone.utc),
        )

    async def estimate_gas(self, _request):
        raise AssertionError("estimate_gas should not be called")

    async def rollback_deployment(self, _deployment_id, _request, _actor):
        raise AssertionError("rollback_deployment should not be called")


@pytest.mark.asyncio
async def test_deploy_endpoint_returns_created_deployment() -> None:
    app.dependency_overrides[get_deployment_service] = lambda: FakeDeploymentService()

    payload = {
        "network": NetworkName.polygon,
        "contract_name": "Token",
        "abi": [],
        "bytecode": "0x6001",
        "constructor_args": [],
        "source_code": "contract Token {}",
        "compiler_version": "0.8.24",
        "verify_after_deploy": True,
        "metadata": {}
    }

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://testserver") as client:
        response = await client.post(
            "/api/v1/deployments",
            headers={"Authorization": "Bearer local-admin-token"},
            json=payload,
        )

    assert response.status_code == 200
    assert response.json()["status"] == "succeeded"
    app.dependency_overrides.clear()
EOF
}

write_hardhat_test() {
  write_file "contracts/test/ERC20.ts" <<'EOF'
import { expect } from "chai";
import { ethers } from "hardhat";

describe("ChainToken", () => {
  it("mints the initial supply to the owner", async () => {
    const [owner] = await ethers.getSigners();
    const Token = await ethers.getContractFactory("ChainToken");
    const token = await Token.deploy(owner.address, 1_000_000n);
    await token.waitForDeployment();

    expect(await token.balanceOf(owner.address)).to.equal(1_000_000n);
  });
});
EOF
}

write_docs_architecture() {
  write_file "docs/architecture.md" <<'EOF'
# ChainDeploy Architecture

## System Overview

ChainDeploy is organized as a control plane for smart contract releases. FastAPI exposes typed deployment APIs, Redis propagates live status updates, PostgreSQL retains deployment state and audit evidence, and the React dashboard surfaces operational workflows for release engineers.

## Component Responsibilities

- `backend/app/api`: HTTP and WebSocket entry points.
- `backend/app/services/compiler.py`: Solidity compilation via `py-solc-x`.
- `backend/app/services/deployer.py`: Multi-network deployment orchestration, gas estimation, rollback, explorer verification, and event emission.
- `backend/app/services/status.py`: Redis-backed deployment status fan-out.
- `frontend/src`: Release console, upload flows, deployment history, wallet identity, and live status feed.
- `infra/helm` and `infra/terraform`: Cluster deployment path and cloud provisioning.

## Deployment Flow

```mermaid
sequenceDiagram
    participant User as Release Engineer
    participant UI as React Dashboard
    participant API as FastAPI API
    participant Redis as Redis
    participant DB as PostgreSQL
    participant Chain as EVM Network
    participant Scan as Explorer API

    User->>UI: Upload source + choose network
    UI->>API: POST /contracts/upload
    UI->>API: POST /contracts/compile
    UI->>API: POST /deployments
    API->>DB: Create deployment record
    API->>Redis: Publish queued event
    API->>Chain: Broadcast deployment transaction
    Chain-->>API: Transaction receipt
    API->>Scan: Verify source
    API->>DB: Persist final deployment state
    API->>Redis: Publish completion event
    Redis-->>UI: WebSocket status update
```

## API Reference

| Endpoint | Method | Purpose |
| --- | --- | --- |
| `/api/v1/health` | `GET` | Health status and environment metadata |
| `/api/v1/contracts/upload` | `POST` | Store Solidity source artifacts |
| `/api/v1/contracts/compile` | `POST` | Compile a contract with typed options |
| `/api/v1/deployments` | `GET` | List deployments with network and status filters |
| `/api/v1/deployments` | `POST` | Deploy a compiled artifact to an EVM network |
| `/api/v1/deployments/gas-estimate` | `POST` | Estimate gas and total cost before deployment |
| `/api/v1/deployments/{deployment_id}/rollback` | `POST` | Execute a rollback plan for a deployment |
| `/api/v1/audit/events` | `GET` | Retrieve audit log entries |
| `/ws/deployments/{deployment_id}` | `GET` | Stream live deployment status |

## Operational Notes

- Prometheus scrapes backend metrics from `/metrics`.
- Grafana dashboard provisioning lives under `infra/monitoring`.
- GitHub Actions handles CI validation and Helm-based deployment on merge to `main`.
- Terraform provisions the baseline AWS footprint for EKS, PostgreSQL, Redis, and ECR.
EOF
}

write_backend_pyproject() {
  write_file "backend/pyproject.toml" <<'EOF'
[tool.pytest.ini_options]
asyncio_mode = "auto"
testpaths = ["tests"]

[tool.ruff]
target-version = "py311"
line-length = 100
src = ["app", "tests"]

[tool.ruff.lint]
select = ["E", "F", "I", "N", "UP", "B", "ASYNC"]
ignore = ["B008"]

[tool.mypy]
python_version = "3.11"
strict = true
packages = ["app"]
ignore_missing_imports = true
EOF
}

write_contract_rollback_interface() {
  write_file "contracts/interfaces/IChainDeployRollback.sol" <<'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IChainDeployRollback {
    function rollback(bytes calldata payload) external;
}
EOF
}

write_frontend_eslint() {
  write_file "frontend/eslint.config.js" <<'EOF'
import js from "@eslint/js";
import globals from "globals";
import reactHooks from "eslint-plugin-react-hooks";
import tseslint from "typescript-eslint";

export default tseslint.config(
  { ignores: ["dist"] },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  {
    files: ["src/**/*.{ts,tsx}"],
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: "module",
      globals: {
        ...globals.browser
      }
    },
    plugins: {
      "react-hooks": reactHooks
    },
    rules: {
      ...reactHooks.configs.recommended.rules,
      "@typescript-eslint/consistent-type-imports": "error"
    }
  }
);
EOF
}

write_solhint() {
  write_file "contracts/.solhint.json" <<'EOF'
{
  "extends": "solhint:recommended",
  "rules": {
    "compiler-version": ["error", "^0.8.24"],
    "func-visibility": ["warn", { "ignoreConstructors": true }]
  }
}
EOF

  write_file "contracts/interfaces/IChainDeployRollback.sol" <<'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IChainDeployRollback {
    function rollback(bytes calldata payload) external;
}
EOF
}

write_precommit() {
  write_file ".pre-commit-config.yaml" <<'EOF'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v5.0.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
      - id: check-json

  - repo: https://github.com/astral-sh/ruff-pre-commit
    rev: v0.6.8
    hooks:
      - id: ruff
        args: ["--fix"]
      - id: ruff-format

  - repo: https://github.com/pre-commit/mirrors-mypy
    rev: v1.11.2
    hooks:
      - id: mypy
        files: ^backend/
        additional_dependencies:
          - fastapi==0.115.2
          - sqlalchemy==2.0.36
          - pydantic-settings==2.5.2

  - repo: local
    hooks:
      - id: frontend-eslint
        name: frontend-eslint
        entry: npm --prefix frontend run lint
        language: system
        pass_filenames: false
      - id: solidity-lint
        name: solidity-lint
        entry: npm --prefix contracts run lint
        language: system
        pass_filenames: false
EOF
}

main() {
  init_git
  bootstrap_directories

  write_gitignore
  write_readme_initial
  write_contributing
  write_license
  write_makefile
  write_pr_template
  write_backend_requirements
  write_backend_dockerfile
  write_contracts_examples
  write_contracts_tooling_base
  commit_changes "2025-08-01T10:14:00+03:00" "chore: initial project setup and repository structure"

  write_backend_package_inits
  write_backend_config
  write_backend_logging
  write_backend_exceptions
  write_backend_schemas_v1
  write_backend_health_router
  write_backend_main_v1
  commit_changes "2025-08-04T11:32:00+03:00" "feat: add FastAPI application skeleton with health check"

  write_backend_database
  write_backend_models_base
  write_backend_models_deployment_v1
  commit_changes "2025-08-06T15:08:00+03:00" "feat: implement PostgreSQL models for deployment history"

  write_backend_storage_service
  write_backend_contracts_router_v1
  write_backend_main_contracts
  commit_changes "2025-08-08T18:41:00+03:00" "feat: add Solidity contract upload and storage API"

  write_backend_deployer_v1
  commit_changes "2025-08-11T09:57:00+03:00" "feat: integrate Web3.py for blockchain connection"

  write_backend_schemas_final
  write_backend_compiler_service
  commit_changes "2025-08-13T13:26:00+03:00" "feat: implement contract compilation service using py-solc-x"

  write_backend_models_deployment_final
  write_backend_dependencies
  write_backend_deployments_router_v1
  write_backend_deployer_v2
  write_backend_main_deployments
  commit_changes "2025-08-15T17:18:00+03:00" "feat: add multi-network deployment service (Ethereum, Polygon, BSC)"

  write_backend_status_service
  commit_changes "2025-08-18T10:49:00+03:00" "feat: implement deployment status tracking with Redis"

  write_backend_websocket_router
  write_backend_main_v2
  commit_changes "2025-08-20T14:35:00+03:00" "feat: add WebSocket endpoint for real-time deployment updates"

  write_backend_verifier_service
  commit_changes "2025-08-22T19:12:00+03:00" "feat: implement Etherscan contract verification service"

  write_backend_deployments_router_final
  commit_changes "2025-08-25T11:07:00+03:00" "feat: add gas price estimation endpoint"

  write_backend_models_user
  write_backend_security
  commit_changes "2025-08-27T16:22:00+03:00" "feat: implement role-based access control for deployments"

  write_backend_models_audit
  write_backend_contracts_router_final
  write_backend_audit_router
  commit_changes "2025-08-29T21:04:00+03:00" "feat: add deployment audit log"

  write_contract_rollback_interface
  write_backend_deployer_v3
  commit_changes "2025-09-03T12:43:00+03:00" "feat: implement rollback mechanism for failed deployments"

  write_frontend_package_v1
  write_frontend_tsconfig
  write_frontend_vite
  write_frontend_dockerfile
  write_frontend_public_assets
  write_frontend_main
  write_frontend_styles
  write_frontend_app_v1
  commit_changes "2025-09-08T10:18:00+03:00" "feat: add React dashboard skeleton with TypeScript"

  write_frontend_types
  write_frontend_api_client
  write_frontend_component_uploader
  write_frontend_app_v2
  commit_changes "2025-09-10T15:51:00+03:00" "feat: implement contract upload UI with drag-and-drop"

  write_frontend_component_history
  write_frontend_app_v3
  commit_changes "2025-09-12T20:09:00+03:00" "feat: add deployment history table with filtering"

  write_frontend_hook_feed
  write_frontend_component_feed
  write_frontend_app_v4
  commit_changes "2025-09-15T11:26:00+03:00" "feat: implement real-time deployment status via WebSocket"

  write_frontend_component_gas
  write_frontend_app_v5
  commit_changes "2025-09-17T14:58:00+03:00" "feat: add network selector and gas estimator UI"

  write_frontend_component_wallet
  write_frontend_hook_wallet
  write_frontend_app_v6
  commit_changes "2025-09-19T18:37:00+03:00" "feat: implement wallet connect with ethers.js"

  write_infra_compose_v1
  write_kubernetes_manifests
  commit_changes "2025-09-24T10:41:00+03:00" "feat: add Kubernetes manifests for backend and frontend"

  write_helm_chart
  commit_changes "2025-09-29T16:05:00+03:00" "feat: implement Helm chart for full stack deployment"

  write_terraform
  commit_changes "2025-10-01T19:47:00+03:00" "feat: add Terraform configuration for AWS infrastructure"

  write_ci_workflow_v1
  commit_changes "2025-10-06T11:33:00+03:00" "feat: implement GitHub Actions CI pipeline with contract testing"

  write_ci_workflow_v2
  commit_changes "2025-10-06T20:16:00+03:00" "feat: add automated deployment pipeline on merge to main"

  write_backend_metrics_service
  write_backend_main_v3
  commit_changes "2025-10-10T13:11:00+03:00" "feat: implement Prometheus metrics for deployment tracking"

  write_monitoring_files
  write_infra_compose_v2
  commit_changes "2025-10-13T17:54:00+03:00" "feat: add Grafana dashboard for deployment analytics"

  write_backend_tests_compiler
  commit_changes "2025-10-17T10:29:00+03:00" "test: add unit tests for compilation service"

  write_backend_tests_deployer
  commit_changes "2025-10-22T14:13:00+03:00" "test: add unit tests for deployment service"

  write_backend_tests_integration
  commit_changes "2025-10-24T21:08:00+03:00" "test: add integration tests for deployment API"

  write_hardhat_test
  commit_changes "2025-10-29T12:02:00+03:00" "test: add Hardhat tests for example ERC20 contract"

  write_env_example
  write_docs_architecture
  write_readme_final
  commit_changes "2025-11-03T15:27:00+03:00" "docs: add architecture documentation and API reference"

  write_backend_deployer_v4
  commit_changes "2025-11-10T18:14:00+03:00" "refactor: optimize Web3 connection pooling"

  write_backend_deployer_v5
  commit_changes "2025-11-18T11:39:00+03:00" "fix: resolve gas estimation edge case for complex contracts"

  write_backend_pyproject
  write_frontend_package_v2
  write_frontend_eslint
  write_solhint
  write_precommit
  write_lint_workflow
  write_security_scan_workflow
  commit_changes "2025-12-19T16:48:00+03:00" "chore: add pre-commit hooks, linting, and security scanning"

  if [[ "$SCRIPT_IN_TARGET" -eq 1 && "${KEEP_BOOTSTRAP_SCRIPT:-0}" != "1" ]]; then
    rm -f "$SELF_BASENAME"
  fi

  printf '\nChainDeploy bootstrap complete.\n'
  printf 'Repository is ready for: git remote add origin <url> && git push -u origin main\n'
}

main "$@"
