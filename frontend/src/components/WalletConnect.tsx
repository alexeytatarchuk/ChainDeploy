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
