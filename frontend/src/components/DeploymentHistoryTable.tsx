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
