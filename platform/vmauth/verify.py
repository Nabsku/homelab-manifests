"""Check each freshly scraped vmauth replica with audience-bound tokens."""

import json
import socket
import ssl
import time
from http.client import HTTPConnection, HTTPException
from ipaddress import ip_address
from pathlib import Path
from urllib.parse import urlencode

PROMETHEUS = "kube-prometheus-stack-prometheus.monitoring.svc.cluster.local."
QUERY = 'timestamp(up{job="vmauth",namespace="monitoring"}==1)'
SERVER = "vmauth.monitoring.svc"
IDENTITY = Path("/identity")


def targets(start: float) -> dict[str, str]:
    conn = HTTPConnection(PROMETHEUS, 9090, timeout=5)
    try:
        conn.request("GET", "/api/v1/query?" + urlencode({"query": QUERY}))
        response = conn.getresponse()
        if response.status != 200:
            raise RuntimeError(f"Prometheus returned HTTP {response.status}")
        result = json.load(response)
    finally:
        conn.close()
    if result["status"] != "success" or result.get("warnings"):
        raise RuntimeError("Prometheus did not return a complete query result")

    replicas: dict[str, str] = {}
    for row in result["data"]["result"]:
        # timestamp(up) returns the scrape time as the value, not the evaluation time.
        if float(row["value"][1]) < max(start, time.time() - 60):
            continue
        host, _, port = row["metric"]["instance"].rpartition(":")
        if port != "8428":
            raise RuntimeError("Unexpected vmauth scrape port")
        replicas[row["metric"]["pod"]] = str(ip_address(host.strip("[]")))
    return replicas


def verify(pod: str, address: str, context: ssl.SSLContext) -> None:
    checks = [
        ("/health", None, 401),
        ("/health", "wrong-audience", 401),
        ("/health", "valid", 200),
        ("/metrics", "valid", 400),
        ("/api/v1/query", "valid", 400),
        ("/prometheus/api/v1/query", "valid", 400),
        ("/victorialogs/select/logsql/query", "valid", 400),
        ("/alertmanager/api/v2/alerts", "valid", 400),
    ]
    for path, credential, expected in checks:
        headers = {"Host": SERVER}
        if credential:
            token = (IDENTITY / credential).read_text().strip()
            if not token:
                raise RuntimeError(f"Empty projected token: {credential}")
            headers["Authorization"] = f"Bearer {token}"
        # Address the scraped Pod directly, but authenticate it against the Service SAN.
        with socket.create_connection((address, 8427), timeout=5) as raw:
            with context.wrap_socket(raw, server_hostname=SERVER) as tls:
                conn = HTTPConnection(SERVER, 8427, timeout=5)
                conn.sock = tls
                conn.request("GET", path, headers=headers)
                with conn.getresponse() as response:
                    if response.status != expected:
                        raise RuntimeError(f"{pod} {path} {credential}: expected {expected}, got {response.status}")
    print(f"{pod}: fresh scrape, TLS, JWT and route checks passed", flush=True)


def main() -> None:
    start = time.time()
    deadline = time.monotonic() + 180
    context = ssl.create_default_context(cafile=str(IDENTITY / "ca.crt"))
    context.minimum_version = ssl.TLSVersion.TLSv1_3
    while time.monotonic() < deadline:
        try:
            replicas = targets(start)
            if len(replicas) == 2 and len(set(replicas.values())) == 2:
                for pod, address in replicas.items():
                    verify(pod, address, context)
                return
            print(f"Waiting for two distinct healthy scrape targets; found {len(replicas)}", flush=True)
        except (OSError, HTTPException) as exc:
            print(f"Connection failed: {type(exc).__name__}; retrying", flush=True)
        time.sleep(5)
    raise SystemExit("Timed out waiting for two healthy vmauth replicas")


if __name__ == "__main__":
    main()
