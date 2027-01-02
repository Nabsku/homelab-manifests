"""Reconcile explicitly mapped Executor source apps. Never edit grants or user accounts.

apps.json maps app source paths to flat /hook filenames. Only mappings activate
apps. Use "create" once, then pin the reported app and (if used) account IDs.
To adopt unmarked source, also pin its reviewed workspace SHA as adoptCommit.
MCP integrations use reviewed source too: beta.97 URL imports auto-deploy
before inspection and do not support static-key setup.
"""
import http.client
import json
from pathlib import Path
import re
import sys

HOST = "executor.apps.homeops.wahner.dev"
SERVICE = "crawl4ai.web-tools.svc.cluster.local:11235"
# Separate from the manifest: an app can only request its reviewed secret and host.
DESTINATIONS = {("crawl4ai", "CRAWL4AI_API_TOKEN"): SERVICE}


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def identifier(value):
    require(isinstance(value, str) and re.fullmatch(r"[a-zA-Z0-9_-]+", value), "Invalid Executor identifier")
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
            conn.request("GET" if body is None else "POST", path, body, headers)
            response = conn.getresponse()
            require(200 <= response.status < 300, f"Executor {path}: HTTP {response.status}")
            return json.load(response)
        finally:
            conn.close()

    context = request("/api/context")
    require(context["organization"] == org and context["role"] == "owner",
            "Unexpected Executor organization or role")
    return lambda path, payload=None: request(base + path, payload)


def files(record):
    result = {f["path"]: f["content"] for f in record["files"]}
    require(len(result) == len(record["files"]), "Duplicate source path")
    return result


def owned_version(record, owner, app):
    require(record["owner"] == owner and record["code"] == app["code"], "Wrong source owner")
    return record["id"]


def deploy(api, owner, slug, spec, mapping, desired):
    name, wanted = spec["name"], mapping["app"]
    source = [{"path": k, "content": v} for k, v in desired.items()]
    matches = [a for a in api("/apps") if a["id"] == wanted or a["slug"] == slug or a["name"] == name]
    creating = wanted == "create"
    if creating:
        require(not matches, "App exists; map its ID explicitly")
        app = api("/apps", {"name": name, "files": source})
    else:
        require(len(matches) == 1 and matches[0]["id"] == wanted, "Missing or ambiguous app mapping")
        app = matches[0]
    require(app["owner"] == owner and app["name"] == name and app["slug"] == slug
            and not app.get("hostDeployment"), "Unexpected app identity or format")
    root = "/apps/" + identifier(app["id"])
    workspace = api(root + "/workspace")
    current = files(workspace)
    revision = workspace["revision"]
    commit = revision["commit"]
    require(workspace["canEdit"] and revision["code"] == app["code"] and current.keys() == desired.keys(),
            "Unexpected workspace or file set")
    managed = json.loads(current["package.json"]).get("managedBy") == spec["managedBy"]
    require(managed or ("adoptCommit" in mapping and mapping["adoptCommit"] == commit),
            "Refusing to overwrite unmanaged workspace")
    version = app.get("activeVersion") or app.get("activeDeployment")
    require(not creating or (not version and current == desired), "Unexpected created workspace")
    active = api(root + "/source") if version else None
    if version:
        require(owned_version(active, owner, app) == version, "Active version changed")
    needs_deploy = not active or files(active) != desired
    if not creating and (needs_deploy or current != desired):
        # A deploy retains compatible account selections. Inspect them before changing code.
        linked(api, owner, app["id"], spec.get("account"), mapping.get("account"))
    if current != desired:
        update = api(root + "/commits", {"expected": commit, "files": source, "message": "Sync " + name})
        require(update["revision"]["code"] == app["code"] and update["removed"]["count"] == 0,
                "Unexpected commit or removed files")
        commit = update["revision"]["commit"]
    if needs_deploy:
        release = api(root + "/deploy", {"commit": commit})["version"]
        require(release["sourceCommit"] == commit, "Unexpected deployment revision")
        version = owned_version(release, owner, app)
        active = api(root + "/source")
    require(version and owned_version(active, owner, app) == version and files(active) == desired,
            "Active source verification failed")
    return app["id"]


def linked(api, owner, app, account, expected):
    rows = api(f"/apps/{app}/accounts/app")
    if expected in (None, "create"):
        require(not rows, "Refusing to replace unmanaged account")
        return None
    require(len(rows) == 1 and rows[0]["requirement"] == account["requirement"]
            and rows[0]["account"]["id"] == expected, "Unexpected app accounts")
    previous = rows[0]["account"]
    require(previous["owner"] == owner and previous["method"] == account["method"]
            and previous["label"] == account["label"], "Unexpected account identity")
    detail = api("/accounts/" + identifier(expected))
    require(detail["canManage"] and detail["account"] == previous
            and [(a["id"], a["owner"]) for a in detail["apps"]] == [(app, owner)],
            "Refusing to refresh shared or unmanaged account")
    return rows[0]


def static_fields(slug, account):
    require(set(account) == {"requirement", "provider", "host", "method", "label", "fields"}
            and account["provider"] and account["label"] and account["host"] and account["fields"],
            "Invalid static account declaration")
    identifier(account["requirement"])
    identifier(account["method"])
    for key in account["fields"].values():
        require(DESTINATIONS.get((slug, key)) == account["host"], "Unapproved credential destination")
    return {field: credential(key) for field, key in account["fields"].items()}


def link(api, owner, app, spec, expected, fields, desired):
    account = spec["account"]
    row = linked(api, owner, app, account, expected)
    previous = row["account"] if row else None
    params = {"account": expected} if previous else {}
    path = f"/apps/{app}/accounts/app/{account['requirement']}/connections"
    connection = api(path, params)
    provider = connection["provider"]
    definition = provider["definition"]
    method = account["method"]
    target = {"app": app, "name": spec["name"], "requirement": account["requirement"]}
    require(connection["owner"] == owner and connection["state"]["status"] == "pending"
            and connection["target"] == target and connection["reconnectAccount"] == previous
            and (not previous or previous["provider"] == provider["id"])
            and definition["name"] == account["provider"] and definition["hosts"] == [account["host"]]
            and set(definition["auth"]) == {method} and definition["auth"][method]["type"] == "secrets",
            "Unexpected account destination")
    active = api(f"/apps/{app}/source")
    require(active["owner"] == owner and files(active) == desired, "Active source changed before link")
    key = identifier(connection["id"])
    saved = api(f"/connections/{key}/submit", {
        "method": method, "label": account["label"], "fields": fields})
    require(saved["provider"] == provider["id"] and saved["id"] == params.get("account", saved["id"]),
            "Unexpected saved account")
    row = linked(api, owner, app, account, saved["id"])
    require(row["account"] == saved and row["signIn"]["state"] == "saved", "Account verification failed")
    return saved["id"]


def prepare(hook, slug, spec, mapping):
    account = spec.get("account")
    require(set(spec) == {"name", "managedBy", "files"} | ({"account"} if account else set()),
            "Invalid source app definition")
    require(re.fullmatch(r"[a-z0-9][a-z0-9-]{0,62}", slug) and spec["managedBy"]
            and re.sub(r"[^a-z0-9]+", "-", spec["name"].lower()).strip("-") == slug,
            "Invalid app identity")
    require(set(mapping) - {"adoptCommit"} == ({"app", "account"} if account else {"app"}),
            "Explicit app and credential mappings required")
    for key, prefix in (("app", "app_"), ("account", "acc_")):
        if key in mapping and mapping[key] != "create":
            require(re.fullmatch(prefix + r"[a-zA-Z0-9_-]+", mapping[key]), "Unexpected mapping ID")
    if mapping["app"] == "create":
        require("adoptCommit" not in mapping and mapping.get("account", "create") == "create",
                "New apps require new accounts")
    if "adoptCommit" in mapping:
        require(re.fullmatch(r"[a-f0-9]{40}", mapping["adoptCommit"]), "Invalid adoption commit")
    mounts = spec["files"]
    require({"index.ts", "package.json"} <= mounts.keys(), "Missing required source files")
    for path, mount in mounts.items():
        require(all(re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_.-]*", part) for part in [path, mount])
                and mount not in ("deploy.py", "bootstrap.py", "writer.py", "apps.json"), "Invalid source path")
    desired = {path: (hook / mount).read_text() for path, mount in mounts.items()}
    require(json.loads(desired["package.json"]).get("managedBy") == spec["managedBy"],
            "Missing desired ownership marker")
    return desired, static_fields(slug, account) if account else None


def provision(manifest, hook):
    require(set(manifest) == {"version", "apps", "mappings"} and manifest["version"] == 1,
            "Unsupported app manifest")
    mappings, apps = manifest["mappings"], manifest["apps"]
    require(isinstance(mappings, dict) and mappings.keys() <= apps.keys(), "Unknown app mapping")
    if not mappings:
        return
    ids = [row[k] for row in mappings.values() for k in ("app", "account")
           if k in row and row[k] != "create"]
    require(len(ids) == len(set(ids)), "Duplicate app or account mapping")
    plans = {slug: prepare(hook, slug, apps[slug], row) for slug, row in mappings.items()}
    org = credential("EXECUTOR_ORGANIZATION")
    api = client(org, credential("EXECUTOR_ACCESS_TOKEN"))
    owner = "organization:" + org
    for slug, (desired, fields) in plans.items():
        spec, row = apps[slug], mappings[slug]
        app = deploy(api, owner, slug, spec, row, desired)
        print(f"Verified {slug}: {app}")
        if fields:
            account = link(api, owner, app, spec, row["account"], fields, desired)
            print(f"Verified {slug} account: {account}")


def unique_object(pairs):
    obj = dict(pairs)
    require(len(obj) == len(pairs), "Duplicate manifest key")
    return obj


def main(hook=Path("/hook")):
    provision(json.loads((hook / "apps.json").read_text(), object_pairs_hook=unique_object), hook)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        sys.exit(f"App reconciliation failed: {type(error).__name__}")
