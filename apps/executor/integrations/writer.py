"""One guarded handoff to the pre-created Secret consumed by PushSecret."""
from base64 import b64encode
from collections.abc import Callable
import http.client
import json
import os
from pathlib import Path
import ssl


SERVICE_ACCOUNT = Path("/var/run/secrets/kubernetes.io/serviceaccount")
OUTPUT = "/api/v1/namespaces/executor/secrets/executor-bootstrap-output"


def _request(operations: list[dict] | None = None) -> dict:
    bearer = (SERVICE_ACCOUNT / "token").read_text().strip()
    if not bearer:
        raise RuntimeError("Missing service account token")
    headers = {"Authorization": "Bearer " + bearer}
    body = None
    if operations is not None:
        headers["Content-Type"] = "application/json-patch+json"
        body = json.dumps(operations).encode()
    conn = http.client.HTTPSConnection(
        os.environ["KUBERNETES_SERVICE_HOST"], int(os.environ["KUBERNETES_SERVICE_PORT_HTTPS"]),
        context=ssl.create_default_context(cafile=SERVICE_ACCOUNT / "ca.crt"), timeout=20)
    try:
        conn.request("GET" if body is None else "PATCH", OUTPUT, body, headers)
        response = conn.getresponse()
        if response.status != 200:
            raise RuntimeError(f"Kubernetes HTTP {response.status}")
        return json.load(response)
    finally:
        conn.close()


def preflight() -> Callable[[str, str], None]:
    secret = _request()
    metadata = secret.get("metadata", {})
    if secret.get("immutable") or metadata.get("deletionTimestamp"):
        raise RuntimeError("Output Secret is immutable or terminating")
    version = metadata.get("resourceVersion")
    if not isinstance(version, str) or not version.strip() or secret.get("data", {}) != {}:
        raise RuntimeError("Expected an empty, versioned output Secret")

    def save(org: str, token: str) -> None:
        nonlocal version
        if not version or not org or not token:
            raise RuntimeError("Invalid or repeated credential handoff")
        expected, version = version, None
        data = {
            "EXECUTOR_ORGANIZATION": b64encode(org.encode()).decode(),
            "EXECUTOR_ACCESS_TOKEN": b64encode(token.encode()).decode(),
        }
        result = _request([
            {"op": "test", "path": "/metadata/resourceVersion", "value": expected},
            {"op": "add", "path": "/data", "value": data},
        ])
        if result.get("data") != data:
            raise RuntimeError("Kubernetes did not confirm both keys")

    return save
