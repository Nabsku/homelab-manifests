"""Check both keys after ESO reads them back. Never log secret contents."""
from hmac import compare_digest
from pathlib import Path


def verify(source, runtime):
    for key in ("EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"):
        expected = (source / key).read_bytes()
        if not expected or not compare_digest(expected, (runtime / key).read_bytes()):
            raise SystemExit("Executor credential round trip failed")


if __name__ == "__main__":
    verify(Path("/source"), Path("/runtime"))
    print("Both Executor credentials verified")
