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
