export type NetworkName = "ethereum" | "goerli" | "polygon" | "bsc";
export type DeploymentStatus =
  | "queued"
  | "compiling"
  | "deploying"
  | "verifying"
  | "succeeded"
  | "failed"
  | "rolled_back";

export interface ContractUploadResponse {
  artifact_id: string;
  filename: string;
  sha256: string;
  storage_path: string;
  received_at: string;
}

export interface DeploymentRecord {
  deployment_id: string;
  network: NetworkName;
  contract_name: string;
  status: DeploymentStatus;
  transaction_hash: string | null;
  contract_address: string | null;
  gas_estimate: number | null;
  gas_used: number | null;
  verified: boolean;
  rollback_tx_hash: string | null;
  explorer_url: string | null;
  created_at: string | null;
}

export interface DeploymentListResponse {
  items: DeploymentRecord[];
}

export interface DeploymentStatusEvent {
  deployment_id: string;
  status: DeploymentStatus;
  detail: string;
  timestamp: string;
  transaction_hash: string | null;
  contract_address: string | null;
  gas_used: number | null;
}

export interface GasEstimateRequest {
  network: NetworkName;
  abi: Array<Record<string, unknown>>;
  bytecode: string;
  constructor_args: unknown[];
}

export interface GasEstimateResponse {
  network: NetworkName;
  base_fee_wei: number;
  gas_price_wei: number;
  gas_limit: number;
  max_total_cost_wei: number;
  confidence: string;
}
