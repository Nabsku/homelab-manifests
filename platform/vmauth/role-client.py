from http.client import HTTPConnection, HTTPException
from os import environ
from time import sleep

HOST = environ["VMAUTH_ROLE_CHECK_SERVICE_HOST"]
CASES = (
    ("GET", "read", 200),
    ("GET", "", 403),
    ("GET", "write", 403),
    ("GET", "read-more", 403),
    ("POST", "read", 403),
    ("GET", "read", 200),
)


def check(port: int, role: str, method: str = "GET") -> int:
    conn = HTTPConnection(HOST, port, timeout=3)
    try:
        headers = {"X-Monitoring-Role": role} if role else {}
        conn.request(method, "/api/v2/silences", headers=headers)
        response = conn.getresponse()
        data = response.read(1024)
        if response.status == 200 and data != b"disposable-role-check":
            raise RuntimeError("unexpected backend")
        return response.status
    finally:
        conn.close()


for port in (9093, 9094, 9095):
    for _ in range(25):
        try:
            if check(port, "read") == 200:
                break
        except (OSError, HTTPException):
            pass
        sleep(1)
    else:
        raise RuntimeError(f"{port}: no positive control")

    for method, role, expected in CASES:
        status = check(port, role, method)
        print(port, method, role or "missing", status, flush=True)
        if status != expected:
            raise RuntimeError(f"{port}: expected {expected}, got {status}")
