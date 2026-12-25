import base64
import http.client
import json
import os
import re
import ssl
import time
import uuid
from pathlib import Path


ACCOUNT = "argocd-mcp"
ARGO = "argocd.apps.homeops.wahner.dev"
BASE = "http://argocd-server.argocd.svc.cluster.local"
IDENTITY = Path("/var/run/secrets/kubernetes.io/serviceaccount")
SECRET = "/api/v1/namespaces/argocd-mcp/secrets/argocd-mcp"
DEPLOYMENT = "/apis/apps/v1/namespaces/argocd-mcp/deployments/argocd-mcp"
LOGIN = "/api/v1/namespaces/argocd/secrets/argocd-mcp-login"
SELF = "/api/v1/account/argocd-mcp"
MARK = "homelab.wahner.dev/credential-id"
DAY = 86400


def request(path, method="GET", body=None, token=None):
    cluster = token is None
    if cluster:
        token = (IDENTITY / "token").read_text().strip()
    host = os.environ["KUBERNETES_SERVICE_HOST"] if cluster else ARGO
    port = int(os.environ["KUBERNETES_SERVICE_PORT"]) if cluster else 443
    ctx = ssl.create_default_context(cafile=str(IDENTITY / "ca.crt") if cluster else None)
    conn = http.client.HTTPSConnection(host, port, context=ctx, timeout=10)
    headers = {"Content-Type": "application/merge-patch+json" if method == "PATCH" else "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    try:
        conn.request(method, path, json.dumps(body) if body is not None else None, headers)
        response = conn.getresponse()
        if not 200 <= response.status < 300:
            raise RuntimeError(f"{method} {path} failed: HTTP {response.status}")
        return json.loads(response.read() or b"{}")
    finally:
        conn.close()


def verify(token):
    if not token:
        raise ValueError("missing credential")
    data = request(SELF, token=token)
    if data.get("name") != ACCOUNT or not data.get("enabled"):
        raise ValueError("unexpected identity")
    return {entry["id"]: entry for entry in data.get("tokens") or []}


def ready(deployment, key):
    status = deployment.get("status", {})
    return (deployment["spec"]["template"]["metadata"].get("annotations", {}).get(MARK) == key
            and status.get("observedGeneration") == deployment["metadata"]["generation"]
            and deployment["spec"].get("replicas") == 1
            and all(status.get(field) == 1 for field in ("replicas", "updatedReplicas", "availableReplicas")))


def rotate():
    secret = request(SECRET)
    meta = secret["metadata"]
    key = meta.get("annotations", {}).get(MARK)
    registry = json.loads(base64.b64decode(secret["data"]["registry.json"]))
    if registry and not (key and re.fullmatch(r"mcp-[0-9a-f]{32}", key)):
        raise RuntimeError("unmanaged registry")
    password = base64.b64decode(request(LOGIN)["data"]["password"]).decode()
    session = request("/api/v1/session", "POST", {"username": ACCOUNT, "password": password}, "")["token"]
    tokens = verify(session)
    if key not in tokens or int(tokens[key]["expiresAt"]) <= time.time() + 30 * DAY:
        key = "mcp-" + uuid.uuid4().hex
        token = request(SELF + "/token", "POST", {"id": key, "expiresIn": 90 * DAY}, session)["token"]
        for attempt in range(6):
            try:
                if key in verify(token):
                    break
            except RuntimeError:
                if attempt == 5:
                    raise
            time.sleep(2)
        else:
            raise RuntimeError("credential not visible")
        value = json.dumps([{"baseUrl": BASE, "token": token}]).encode()
        request(SECRET, "PATCH", {"metadata": {"resourceVersion": meta["resourceVersion"], "annotations": {MARK: key}},
                                  "data": {"registry.json": base64.b64encode(value).decode()}})
    else:
        token = registry[0]["token"]
    current = request(SECRET)
    if (current["metadata"]["annotations"][MARK] != key or
            json.loads(base64.b64decode(current["data"]["registry.json"])) != [{"baseUrl": BASE, "token": token}]):
        raise RuntimeError("registry changed")
    if key not in verify(token):
        raise RuntimeError("credential not registered")
    deployment = request(DEPLOYMENT)
    if deployment["spec"]["template"]["metadata"].get("annotations", {}).get(MARK) != key:
        request(DEPLOYMENT, "PATCH", {"metadata": {"resourceVersion": deployment["metadata"]["resourceVersion"]},
                                      "spec": {"template": {"metadata": {"annotations": {MARK: key}}}}})
    for _ in range(24):
        if ready(request(DEPLOYMENT), key):
            break
        time.sleep(5)
    else:
        raise RuntimeError("rollout incomplete")
    if not ready(request(DEPLOYMENT), key):
        raise RuntimeError("deployment changed")
    for old, entry in verify(token).items():
        if old != key and re.fullmatch(r"mcp-[0-9a-f]{32}", old) and int(entry["issuedAt"]) < time.time() - 600:
            if request(SECRET)["metadata"]["annotations"][MARK] != key or not ready(request(DEPLOYMENT), key):
                raise RuntimeError("concurrent rotation")
            request(SELF + "/token/" + old, "DELETE", token=session)
            if old in verify(token):
                raise RuntimeError("retirement not confirmed")
    print("Credential verified and deployment ready")


if __name__ == "__main__":
    try:
        rotate()
    except RuntimeError as error:
        raise SystemExit(str(error)) from None
    except Exception as error:
        raise SystemExit(f"Credential rotation failed: {type(error).__name__}") from None
