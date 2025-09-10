import { useRef, useState } from "react";

import { uploadContract } from "../api/client";

interface ContractUploaderProps {
  onUploaded: (artifactId: string) => void;
}

export function ContractUploader({ onUploaded }: ContractUploaderProps) {
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [dragActive, setDragActive] = useState(false);
  const [statusMessage, setStatusMessage] = useState("Drop a Solidity file or browse from disk.");

  async function handleFiles(files: FileList | null) {
    const file = files?.[0];
    if (!file) {
      return;
    }

    try {
      setStatusMessage("Uploading source artifact...");
      const result = await uploadContract(file);
      setStatusMessage(`Stored ${result.filename} as artifact ${result.artifact_id}.`);
      onUploaded(result.artifact_id);
    } catch (error) {
      setStatusMessage(error instanceof Error ? error.message : "Upload failed.");
    }
  }

  return (
    <section className="panel card">
      <h2>Contract Intake</h2>
      <p className="muted">
        Drag a Solidity contract into the release lane. Uploads are persisted before compilation to preserve
        artifact provenance.
      </p>
      <div
        className={`dropzone ${dragActive ? "active" : ""}`}
        onDragOver={(event) => {
          event.preventDefault();
          setDragActive(true);
        }}
        onDragLeave={() => setDragActive(false)}
        onDrop={(event) => {
          event.preventDefault();
          setDragActive(false);
          void handleFiles(event.dataTransfer.files);
        }}
      >
        <div>
          <p className="mono">{statusMessage}</p>
          <button className="button" onClick={() => fileInputRef.current?.click()} type="button">
            Select file
          </button>
          <input
            ref={fileInputRef}
            type="file"
            accept=".sol"
            hidden
            onChange={(event) => void handleFiles(event.target.files)}
          />
        </div>
      </div>
    </section>
  );
}
