from __future__ import annotations

from prometheus_client import Counter, Gauge, Histogram

REQUEST_LATENCY_SECONDS = Histogram(
    "chaindeploy_request_latency_seconds",
    "Latency of FastAPI requests.",
    ["method", "route"],
)

DEPLOYMENT_COUNTER = Counter(
    "chaindeploy_deployments_total",
    "Count of deployments by network and terminal state.",
    ["network", "status"],
)

ACTIVE_DEPLOYMENTS = Gauge(
    "chaindeploy_active_deployments",
    "Number of active deployments by network.",
    ["network"],
)

GAS_USED_HISTOGRAM = Histogram(
    "chaindeploy_gas_used",
    "Observed gas usage for successful deployments.",
    ["network", "contract_name"],
    buckets=(50_000, 100_000, 250_000, 500_000, 1_000_000, 2_500_000, 5_000_000),
)


def observe_request(method: str, route: str, duration_seconds: float) -> None:
    REQUEST_LATENCY_SECONDS.labels(method=method, route=route).observe(duration_seconds)


def deployment_started(network: str) -> None:
    ACTIVE_DEPLOYMENTS.labels(network=network).inc()


def deployment_finished(network: str, status: str, gas_used: int | None, contract_name: str) -> None:
    ACTIVE_DEPLOYMENTS.labels(network=network).dec()
    DEPLOYMENT_COUNTER.labels(network=network, status=status).inc()
    if gas_used is not None and status == "succeeded":
        GAS_USED_HISTOGRAM.labels(network=network, contract_name=contract_name).observe(gas_used)
