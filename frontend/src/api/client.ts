import type {
  ContractUploadResponse,
  DeploymentListResponse,
  GasEstimateRequest,
  GasEstimateResponse
} from "../types";

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? "http://localhost:8000/api/v1";
const API_TOKEN = import.meta.env.VITE_API_TOKEN ?? "local-admin-token";

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, {
    ...init,
    headers: {
      Authorization: `Bearer ${API_TOKEN}`,
      ...(init?.headers ?? {})
    }
  });

  if (!response.ok) {
    const errorBody = await response.text();
    throw new Error(errorBody || `Request failed: ${response.status}`);
  }

  return (await response.json()) as T;
}

export async function uploadContract(file: File): Promise<ContractUploadResponse> {
  const form = new FormData();
  form.append("file", file);
  return request<ContractUploadResponse>("/contracts/upload", {
    method: "POST",
    body: form
  });
}

export async function listDeployments(
  filters: { network?: string; status?: string } = {}
): Promise<DeploymentListResponse> {
  const params = new URLSearchParams();
  if (filters.network) {
    params.set("network", filters.network);
  }
  if (filters.status) {
    params.set("status", filters.status);
  }

  const suffix = params.toString() ? `?${params.toString()}` : "";
  return request<DeploymentListResponse>(`/deployments${suffix}`);
}

export async function estimateGas(payload: GasEstimateRequest): Promise<GasEstimateResponse> {
  return request<GasEstimateResponse>("/deployments/gas-estimate", {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    body: JSON.stringify(payload)
  });
}
