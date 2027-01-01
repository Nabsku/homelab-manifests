"""One create-only handoff. No read, overwrite or retry after an uncertain result."""
import http.client
import json


def post(path, payload, bearer=None):
    headers = {"Content-Type": "application/json"}
    if bearer:
        headers["Authorization"] = "Bearer " + bearer
    conn = http.client.HTTPSConnection("app.infisical.com", timeout=20)
    try:
        conn.request("POST", path, json.dumps(payload).encode(), headers)
        response = conn.getresponse()
        if not 200 <= response.status < 300:
            raise RuntimeError(f"Infisical HTTP {response.status}")
        return json.load(response)
    finally:
        conn.close()


def login(project, client, secret):
    if not all((project, client, secret)):
        raise ValueError("Missing bootstrap credentials")
    access = post("/api/v1/auth/universal-auth/login", {
        "clientId": client, "clientSecret": secret})["accessToken"]
    if not access:
        raise RuntimeError("No Infisical access token")

    def save(org, token):
        nonlocal access
        if not access or not org or not token:
            raise RuntimeError("Invalid or repeated credential handoff")
        bearer, access = access, None
        values = {"EXECUTOR_ORGANIZATION": org, "EXECUTOR_ACCESS_TOKEN": token}
        result = post("/api/v4/secrets/batch", {
            "projectId": project, "environment": "prod", "secretPath": "/kubernetes/Executor",
            "secrets": [{"secretKey": k, "secretValue": v} for k, v in values.items()],
        }, bearer)
        created = result.get("secrets", [])
        if len(created) != len(values) or {item["secretKey"] for item in created} != set(values):
            raise RuntimeError("Infisical did not confirm both keys")

    return save
