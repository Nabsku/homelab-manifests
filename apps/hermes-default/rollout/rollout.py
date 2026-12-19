"""PostSync: evict only the stale, healthy child of the running Sandbox."""

import json
import os
import re
import ssl
import time
from http.client import HTTPSConnection
from pathlib import Path
from typing import Any

NAME = "hermes-default"
POD = f"/api/v1/namespaces/{NAME}/pods/{NAME}"
SANDBOX = f"/apis/agents.x-k8s.io/v1beta1/namespaces/{NAME}/sandboxes/{NAME}"
SA = Path("/var/run/secrets/kubernetes.io/serviceaccount")
Resource = dict[str, Any]


class Kubernetes:
    def __init__(self) -> None:
        self.context = ssl.create_default_context(cafile=str(SA / "ca.crt"))

    def request(self, path: str, body: Resource | None = None) -> Resource | None:
        client = HTTPSConnection(os.environ["KUBERNETES_SERVICE_HOST"], 443, context=self.context, timeout=10)
        headers = {"Authorization": "Bearer " + (SA / "token").read_text().strip(), "Content-Type": "application/json"}
        try:
            client.request("POST" if body else "GET", path, json.dumps(body) if body else None, headers)
            response = client.getresponse()
            if response.status == 404 and path == POD:
                return None
            if response.status not in (200, 201, 202):
                raise RuntimeError(f"{path}: HTTP {response.status}")
            return json.load(response) if not body else None
        finally:
            client.close()

    def get(self, path: str) -> Resource | None:
        return self.request(path)

    def evict(self, uid: str) -> None:
        self.request(
            POD + "/eviction",
            {
                "apiVersion": "policy/v1",
                "kind": "Eviction",
                "metadata": {"name": NAME, "namespace": NAME},
                "deleteOptions": {"preconditions": {"uid": uid}},
            },
        )


def revision(spec: Resource) -> str | None:
    (gateway,) = [c for c in spec["containers"] if c["name"] == "gateway"]
    values = [e["value"] for e in gateway["env"] if e["name"] == "HERMES_REVISION"]
    if not values:
        return None  # First deployment of the hook.
    (value,) = values
    return value


def target(api: Kubernetes, expected: str) -> tuple[str, int]:
    sandbox = api.get(SANDBOX)
    if not sandbox or sandbox["metadata"].get("deletionTimestamp") or sandbox["spec"]["operatingMode"] != "Running":
        raise RuntimeError("Sandbox is not running")
    if revision(sandbox["spec"]["podTemplate"]["spec"]) != expected:
        raise RuntimeError("Sandbox does not match this sync")
    return sandbox["metadata"]["uid"], sandbox["metadata"]["generation"]


def rollout(api: Kubernetes, expected: str, *, interval: float = 4, timeout: float = 900) -> None:
    if not re.fullmatch(r"hermes-revision-[a-z0-9]{10}", expected):
        raise ValueError("Missing Kustomize revision")
    identity = target(api, expected)
    deadline = time.monotonic() + timeout
    outgoing = None
    while time.monotonic() < deadline:
        pod = api.get(POD)
        if pod:
            meta = pod["metadata"]
            owners = [ref for ref in meta["ownerReferences"] if ref.get("controller")]
            if len(owners) != 1 or (owners[0]["kind"], owners[0]["name"], owners[0]["uid"]) != ("Sandbox", NAME, identity[0]):
                raise RuntimeError("Not the Sandbox child")
            uid = meta["uid"]
            ready = any(c["type"] == "Ready" and c["status"] == "True" for c in pod.get("status", {}).get("conditions", []))
            if uid != outgoing and not meta.get("deletionTimestamp") and ready:
                if target(api, expected) != identity:
                    raise RuntimeError("Sandbox changed during rollout")
                if revision(pod["spec"]) == expected:
                    print(f"Ready: {uid} at {expected}")
                    return
                if outgoing:
                    raise RuntimeError("Replacement has the wrong revision")
                outgoing = uid
                print(f"Evicting stale Pod {uid}", flush=True)
                api.evict(uid)
        time.sleep(interval)
    raise TimeoutError("No ready Pod at the requested revision")


if __name__ == "__main__":
    rollout(Kubernetes(), os.environ["HERMES_REVISION"])
