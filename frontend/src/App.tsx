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
