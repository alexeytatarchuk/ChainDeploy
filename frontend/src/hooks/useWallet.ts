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
