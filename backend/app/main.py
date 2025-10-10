from __future__ import annotations

import time
from collections.abc import Awaitable, Callable
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from prometheus_client import make_asgi_app
from starlette.responses import Response

from app.api.audit import router as audit_router
from app.api.contracts import router as contracts_router
from app.api.deployments import router as deployments_router
from app.api.health import router as health_router
from app.api.websocket import router as websocket_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging
from app.services import metrics
from app.services.deployer import Web3ConnectionPool
from app.services.status import DeploymentStatusBroker

settings = get_settings()
configure_logging(settings.log_level)


@asynccontextmanager
async def lifespan(_: FastAPI):
    app.state.connection_pool = Web3ConnectionPool(settings)
    app.state.status_broker = DeploymentStatusBroker(settings.redis_url)
    yield
    await app.state.connection_pool.close()
    await app.state.status_broker.close()


app = FastAPI(title=settings.app_name, version="0.1.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(health_router, prefix=settings.api_prefix, tags=["health"])
app.include_router(contracts_router, prefix=settings.api_prefix, tags=["contracts"])
app.include_router(deployments_router, prefix=settings.api_prefix, tags=["deployments"])
app.include_router(audit_router, prefix=settings.api_prefix, tags=["audit"])
app.include_router(websocket_router, tags=["websocket"])

if settings.metrics_enabled:
    app.mount("/metrics", make_asgi_app())


@app.middleware("http")
async def measure_request_latency(
    request: Request,
    call_next: Callable[[Request], Awaitable[Response]],
) -> Response:
    started_at = time.perf_counter()
    response = await call_next(request)
    metrics.observe_request(
        request.method,
        request.url.path,
        time.perf_counter() - started_at,
    )
    return response


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
