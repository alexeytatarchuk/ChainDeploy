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
