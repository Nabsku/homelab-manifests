"""Publish the projected public certificate, never the CA signing key."""

import http.client
import json
import os
import ssl
import sys
import time
from pathlib import Path

TARGET = "/api/v1/namespaces/iron-proxy/configmaps/monitoring-public-ca"


def public_ca(pem: str) -> str:
    # Re-encode just one DER certificate. Reject any other PEM blocks or trailing material.
    normalized = ssl.DER_cert_to_PEM_cert(ssl.PEM_cert_to_DER_cert(pem))
    if normalized.strip() != pem.strip():
        raise ValueError("unexpected certificate encoding")
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.load_verify_locations(cadata=normalized)
    if ctx.cert_store_stats()["x509_ca"] != 1:
        raise ValueError("not a CA")
    (cert,) = ctx.get_ca_certs()
    if not cert or cert["subject"] != cert["issuer"] or cert["subject"] != ((("commonName", "Monitoring CA"),),):
        raise ValueError("unexpected CA")
    if (
        not ssl.cert_time_to_seconds(str(cert["notBefore"]))
        <= time.time()
        < ssl.cert_time_to_seconds(str(cert["notAfter"]))
    ):
        raise ValueError("CA not valid now")
    return normalized


def publish() -> None:
    pem = public_ca(Path("/public/ca.crt").read_text(encoding="ascii"))
    token = Path("/identity/token").read_text(encoding="ascii").strip()
    ctx = ssl.create_default_context(cafile="/identity/ca.crt")
    conn = http.client.HTTPSConnection(os.environ["KUBERNETES_SERVICE_HOST"], 443, context=ctx, timeout=10)
    try:
        conn.request(
            "PATCH",
            TARGET,
            json.dumps({"data": {"ca.crt": pem}}),
            {"Content-Type": "application/merge-patch+json", "Authorization": "Bearer " + token},
        )
        response = conn.getresponse()
        if response.status != 200 or json.loads(response.read(65536))["data"]["ca.crt"] != pem:
            raise ValueError("publication failed")
    finally:
        conn.close()


if __name__ == "__main__":
    try:
        publish()
    except (OSError, ValueError, TypeError, KeyError, http.client.HTTPException):
        sys.exit("Could not validate or publish monitoring CA")
