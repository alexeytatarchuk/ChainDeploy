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
