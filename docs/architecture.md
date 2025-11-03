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
