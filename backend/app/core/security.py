from __future__ import annotations

from collections.abc import Callable

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel, Field

from app.core.config import Settings, get_settings
from app.core.exceptions import AuthorizationError


class ActorContext(BaseModel):
    actor: str
    roles: set[str] = Field(default_factory=set)


bearer_scheme = HTTPBearer(auto_error=False)


async def get_current_actor(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    settings: Settings = Depends(get_settings),
) -> ActorContext:
    if credentials is None:
        raise AuthorizationError("Missing bearer token")

    token = credentials.credentials
    token_config = settings.auth_tokens.get(token)
    if token_config is None:
        raise AuthorizationError("Unknown deployment token")

    return ActorContext(actor=token_config.actor, roles=set(token_config.roles))


def require_roles(*required_roles: str) -> Callable[[ActorContext], ActorContext]:
    async def dependency(actor: ActorContext = Depends(get_current_actor)) -> ActorContext:
        if not set(required_roles).intersection(actor.roles):
            raise AuthorizationError(
                "Caller is not authorized for this action",
                context={"required_roles": sorted(required_roles), "actor": actor.actor},
            )
        return actor

    return dependency
