"""Reconcile the Git-owned reader and refresh its app credential after sync."""
import http.client
import json
from pathlib import Path
import re
import sys

HOST = "executor.apps.homeops.wahner.dev"
SERVICE = "crawl4ai.web-tools.svc.cluster.local:11235"
NAME = "Crawl4AI"
LABEL = "Crawl4AI (GitOps)"


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def identifier(value):
    require(re.fullmatch(r"[a-zA-Z0-9_-]+", value), "Invalid Executor identifier")
    return value


def credential(key):
    value = (Path("/credentials") / key).read_text().strip()
    require(value, f"Missing {key}")
    return value


def client(org, access):
    base = "/api/organizations/" + identifier(org)
    headers = {"Authorization": "Bearer " + access, "Content-Type": "application/json"}

    def request(path, payload=None):
        conn = http.client.HTTPSConnection(HOST, timeout=90)
        try:
            body = None if payload is None else json.dumps(payload).encode()
            conn.request("GET" if body is None else "POST", base + path, body, headers)
            response = conn.getresponse()
            require(200 <= response.status < 300, f"Executor {path}: HTTP {response.status}")
            return json.load(response)
        finally:
            conn.close()

    return request


def files(record):
    result = {f["path"]: f["content"] for f in record["files"]}
    require(len(result) == len(record["files"]), "Duplicate source path")
    return result


def deploy(api, desired):
    source = [{"path": k, "content": v} for k, v in desired.items()]
    matches = [a for a in api("/apps") if a["slug"] == "crawl4ai" or a["name"] == NAME]
    require(len(matches) <= 1, "Ambiguous reader app")
    app = matches[0] if matches else api("/apps", {"name": NAME, "files": source})
    require(app["name"] == NAME and app["slug"] == "crawl4ai", "Reader identity conflict")
    root = "/apps/" + identifier(app["id"])
    workspace = api(root + "/workspace")
    current = files(workspace)
    require(current.keys() == desired.keys() and
            json.loads(current["package.json"]).get("managedBy") == "homelab/executor-reader",
            "Refusing to overwrite unmanaged workspace")
    commit = workspace["revision"]["commit"]
    if current != desired:
        update = api(root + "/commits", {"expected": commit, "files": source,
                                         "message": "Sync Crawl4AI reader"})
        commit = update["revision"]["commit"]
    version = app.get("activeVersion") or app.get("activeDeployment")
    active = api(root + "/source") if version else None
    if not active or files(active) != desired:
        release = api(root + "/deploy", {"commit": commit})["version"]
        require(release["sourceCommit"] == commit, "Unexpected deployment revision")
        version = release["id"]
        active = api(root + "/source")
    require(version and active["id"] == version and files(active) == desired,
            "Active reader verification failed")
    return app["id"]


def link(api, app, token):
    path = f"/apps/{app}/accounts/app"

    def linked():
        rows = api(path)
        if not rows:
            return {"account": None}
        require(len(rows) == 1 and rows[0]["requirement"] == "crawl4ai", "Unexpected accounts")
        return rows[0]

    previous = linked()["account"]
    params = {}
    if previous:
        require(previous["label"] == LABEL and previous["method"] == "bearerToken",
                "Refusing to replace unmanaged account")
        params["account"] = previous["id"]
    connection = api(path + "/crawl4ai/connections", params)
    target = connection["target"]
    provider = connection["provider"]["definition"]
    require(target["app"] == app and target["requirement"] == "crawl4ai" and
            target["name"] == NAME and provider["hosts"] == [SERVICE] and
            provider["name"] == NAME and set(provider["auth"]) == {"bearerToken"} and
            (connection["reconnectAccount"] or {}).get("id") == params.get("account"),
            "Unexpected account destination")
    key = identifier(connection["id"])
    saved = api(f"/connections/{key}/submit", {
        "method": "bearerToken", "label": LABEL, "fields": {"token": token}})
    row = linked()
    require(row["account"]["id"] == saved["id"] == params.get("account", saved["id"]) and
            row["signIn"]["state"] == "saved", "Account verification failed")


def main():
    api = client(credential("EXECUTOR_ORGANIZATION"), credential("EXECUTOR_ACCESS_TOKEN"))
    token = credential("CRAWL4AI_API_TOKEN")
    desired = {name: (Path("/hook") / name).read_text()
               for name in ("index.ts", "reader.ts", "package.json")}
    link(api, deploy(api, desired), token)
    print("Active reader and app account verified")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        sys.exit(f"Reader reconciliation failed: {type(error).__name__}")
