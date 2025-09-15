import type { DeploymentStatusEvent } from "../types";

interface DeploymentStatusFeedProps {
  events: DeploymentStatusEvent[];
}

export function DeploymentStatusFeed({ events }: DeploymentStatusFeedProps) {
  return (
    <section className="panel card">
      <h2>Live Status Feed</h2>
      <div className="feed">
        {events.length === 0 ? (
          <div className="feed-item">
            <p className="muted">Select a deployment to start streaming status updates.</p>
          </div>
        ) : (
          events.map((event) => (
            <article className="feed-item" key={`${event.timestamp}-${event.status}`}>
              <div className="pill-row">
                <span className="badge warning">{event.status}</span>
                <span className="mono">{event.transaction_hash ?? "transaction pending"}</span>
              </div>
              <p>{event.detail}</p>
              <time dateTime={event.timestamp}>{new Date(event.timestamp).toLocaleString()}</time>
            </article>
          ))
        )}
      </div>
    </section>
  );
}
