import base64
import json
import os
import ssl
from http.client import HTTPSConnection
from pathlib import Path


IDENTITY = Path("/identity")
TARGET = "/api/v1/namespaces/envoy-gateway-system/configmaps/inference-jwks"


def request(method, path, body=None):
    context = ssl.create_default_context(cafile=str(IDENTITY / "ca.crt"))
    conn = HTTPSConnection(os.environ["KUBERNETES_SERVICE_HOST"], 443, context=context, timeout=10)
    headers = {"Authorization": "Bearer " + (IDENTITY / "token").read_text().strip()}
    if body is not None:
        headers["Content-Type"] = "application/merge-patch+json"
    try:
        conn.request(method, path, body, headers)
        response = conn.getresponse()
        if response.status != 200:
            raise RuntimeError(f"{method} {path}: HTTP {response.status}")
        return json.load(response)
    finally:
        conn.close()


def validated(document):
    keys = document["keys"]
    if not isinstance(keys, list) or not keys:
        raise ValueError("Missing signing keys")
    seen = set()
    for key in keys:
        if (key.get("use") != "sig" or key.get("kty") != "RSA" or key.get("alg") != "RS256"
                or not all(isinstance(key.get(k), str) and key[k] for k in ("kid", "n", "e"))):
            raise ValueError("Expected Kubernetes RS256 signing keys")
        if set(key) != {"use", "kty", "kid", "alg", "n", "e"} or key["kid"] in seen:
            raise ValueError("Unexpected or duplicate signing key")
        seen.add(key["kid"])
        for field in ("n", "e"):
            value = key[field]
            raw = base64.b64decode(value + "=" * (-len(value) % 4), altchars=b"-_", validate=True)
            if not raw or raw[0] == 0 or base64.urlsafe_b64encode(raw).decode().rstrip("=") != value:
                raise ValueError("Invalid key encoding")
    return json.dumps({"keys": keys}, sort_keys=True, separators=(",", ":"))


def main():
    jwks = validated(request("GET", "/openid/v1/jwks"))
    if request("GET", TARGET).get("data", {}).get("jwks") == jwks:
        print("JWKS unchanged")
        return
    request("PATCH", TARGET, json.dumps({"data": {"jwks": jwks}}))
    if request("GET", TARGET)["data"]["jwks"] != jwks:
        raise RuntimeError("JWKS read-back mismatch")
    print("JWKS updated")


if __name__ == "__main__":
    main()
