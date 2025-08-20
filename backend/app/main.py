from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.api.contracts import router as contracts_router
from app.api.deployments import router as deployments_router
from app.api.health import router as health_router
from app.api.websocket import router as websocket_router
from app.core.config import get_settings
from app.core.exceptions import ChainDeployError
from app.core.logging import configure_logging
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
app.include_router(websocket_router, tags=["websocket"])


@app.exception_handler(ChainDeployError)
async def handle_application_error(_: Request, exc: ChainDeployError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail, "code": exc.code, "context": exc.context},
    )
