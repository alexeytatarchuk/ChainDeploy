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
