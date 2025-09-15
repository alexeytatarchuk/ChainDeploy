import { useEffect, useState } from "react";

import type { DeploymentStatusEvent } from "../types";

const WS_BASE_URL =
  (import.meta.env.VITE_WS_BASE_URL as string | undefined) ??
  "ws://localhost:8000/ws/deployments";

export function useDeploymentFeed(deploymentId: string | null) {
  const [events, setEvents] = useState<DeploymentStatusEvent[]>([]);

  useEffect(() => {
    if (!deploymentId) {
      setEvents([]);
      return;
    }

    const socket = new WebSocket(`${WS_BASE_URL}/${deploymentId}`);
    socket.onmessage = (message) => {
      const payload = JSON.parse(message.data) as DeploymentStatusEvent;
      setEvents((current) => [payload, ...current].slice(0, 25));
    };

    return () => socket.close();
  }, [deploymentId]);

  return events;
}
