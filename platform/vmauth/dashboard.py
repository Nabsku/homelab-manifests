"""Read production dashboards and replay representative targets via Grafana."""

import json
import math
from http.client import HTTPSConnection
from pathlib import Path
from urllib.parse import urlencode

IDENTITY = Path("/identity")
GRAFANA = "grafana.apps.homeops.wahner.dev"
PROXY = "/api/datasources/proxy/uid/prometheus/api/v1/query?"
PANELS = [
    ("6be0s85Mk", "Dashboards", "grafana_stat_totals_dashboard"),
    ("9fa0d141-d019-4ad7-8bc5-42196ee308bd", "Prometheus Stats", "prometheus_build_info"),
    ("efa86fd1d0c121a26444b636a3f509a8", "CPU Utilisation", "cluster:node_cpu:ratio_rate5m"),
]


def get(path, *, datasource=False, expected=200):
    headers = {"Authorization": "Bearer " + (IDENTITY / "grafana").read_text().strip()}
    if datasource:
        # The Viewer authenticates to Grafana; only this projected JWT goes to vmauth.
        headers["X-DS-Authorization"] = "Bearer " + (IDENTITY / "datasource").read_text().strip()
    conn = HTTPSConnection(GRAFANA, timeout=15)
    try:
        conn.request("GET", path, headers=headers)
        response = conn.getresponse()
        if response.status != expected:
            raise RuntimeError(f"{path.split('?')[0]}: expected {expected}, got {response.status}")
        if expected == 200:
            return json.load(response)
    finally:
        conn.close()


def expression(uid, title, metric):
    dashboard = get("/api/dashboards/uid/" + uid)["dashboard"]
    targets = [target for panel in dashboard["panels"] if panel.get("title") == title
               for target in panel.get("targets", []) if metric in target.get("expr", "")]
    if len(targets) != 1 or targets[0]["datasource"]["uid"] not in ("prometheus", "$datasource", "${datasource}"):
        raise RuntimeError(f"Unexpected target for {uid}: {title}")
    # The cluster recording rule has no external cluster label in local Prometheus.
    return (targets[0]["expr"].replace('cluster="$cluster"', 'cluster=""')
            .replace("$cluster", ".*").replace("$job", ".*").replace("$instance", ".*"))


def main():
    ds = get("/api/datasources/uid/prometheus")
    settings = ds["jsonData"]
    if not (ds["uid"] == "prometheus" and ds["isDefault"] and ds["type"] == "prometheus" and ds["access"] == "proxy"
            and ds["url"].rstrip("/") == "https://vmauth.monitoring.svc.cluster.local:8427/prometheus"
            and settings["oauthPassThru"] and settings["tlsAuthWithCACert"]
            and not settings.get("tlsSkipVerify") and ds["secureJsonFields"]["tlsCACert"]):
        raise RuntimeError("Unexpected default Prometheus datasource or TLS configuration")
    for uid, title, metric in PANELS:
        path = PROXY + urlencode({"query": expression(uid, title, metric)})
        # Grafana translates an upstream 401 into 400 for a Viewer without an OAuth session.
        get(path, expected=400)
        result = get(path, datasource=True)
        rows = result["data"]["result"]
        if result["status"] != "success" or not rows or not all(math.isfinite(float(r["value"][1])) for r in rows):
            raise RuntimeError(f"No usable samples for {uid}: {title}")
        print(f"{uid}: {title}: {len(rows)} series, unauthenticated query rejected", flush=True)
    get(PROXY + "query=up", datasource=True, expected=400)
    print("Unlisted expression rejected", flush=True)


if __name__ == "__main__":
    main()
