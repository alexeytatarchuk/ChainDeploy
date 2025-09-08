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
