"""Prepare reviewed startup overrides for the rootless Kata gateway."""

import hashlib
import subprocess
import sys
from pathlib import Path

HOOK = Path("/opt/hermes/docker/stage2-hook.sh")
REVIEWED = "4d4975d00804bf53036ce6863e6b9c703bbeb600fb889161bafd132c274d62c2"
LOOP = b"for sub in profiles cron installs cache/uv platforms/pairing pairing; do"

ADAPTER = Path("/opt/hermes/plugins/platforms/telegram/adapter.py")
ADAPTER_SHA = "9076b5dec216bd9fdd0a5187ac51a03b767ecac3463211acf6edbe88c53488ce"
START = b"        context_token = _POLLING_GENERATION_CONTEXT.set(generation)\n"
SEND = b"                result = await super().do_request(*args, **kwargs)\n"
# NousResearch/hermes-agent#160841: keep PTB's one updater, offset and readiness gate.
FIRST_POLL = b'''                if generation is not None and generation == getattr(adapter, "_short_poll_generation", None):
                    adapter._short_poll_generation = None
                    data = kwargs.get("request_data")
                    if data is not None and data.json_parameters.get("timeout") == "10":
                        from types import SimpleNamespace
                        kwargs["request_data"] = SimpleNamespace(
                            json_parameters={**data.json_parameters, "timeout": "0"}, multipart_data=data.multipart_data)
'''


def prepare_adapter(source: bytes) -> bytes:
    if hashlib.sha256(source).hexdigest() != ADAPTER_SHA or source.count(START) != 1 or source.count(SEND) != 1:
        return source
    # Only the strict cold-start path disables the background progress verifier.
    arm = b"        self._short_poll_generation = None if schedule_verifier else generation\n"
    return source.replace(START, arm + START).replace(SEND, FIRST_POLL + SEND)


def prepare(source: bytes, destination: Path) -> bool:
    matched = hashlib.sha256(source).hexdigest() == REVIEWED and source.count(LOOP) == 1
    if matched:
        source = source.replace(LOOP, LOOP.replace(b" installs cache/uv", b""))
    else:
        print("Unrecognized Hermes stage2 hook; keeping upstream ownership checks", file=sys.stderr)
    destination.write_bytes(source)
    destination.chmod(0o755)
    return matched


if __name__ == "__main__":
    output = Path(sys.argv[1]) / HOOK.name
    original = HOOK.read_bytes()
    applied = prepare(original, output)
    adapter = ADAPTER.read_bytes()
    patched = prepare_adapter(adapter)
    if patched == adapter:
        print("Unrecognized Telegram adapter; keeping upstream polling", file=sys.stderr)
    (output.parent / ADAPTER.name).write_bytes(patched)
    if sys.argv[2:] == ["--check"]:
        assert patched != adapter, "Review the Telegram adapter or remove the first-poll override"
        assert prepare_adapter(adapter + b"\n") == adapter + b"\n"
        if not applied:
            sys.exit("Review the updated hook or remove the workaround")
        launcher = Path("/etc/cont-init.d/01-hermes-setup").read_text()
        assert f"exec {HOOK}" in launcher.splitlines()
        assert output.read_bytes() == original.replace(b"cron installs cache/uv platforms", b"cron platforms", 1)
        subprocess.run(["/bin/sh", "-n", str(output)], check=True)
        changed = original + b"\n# upstream change\n"
        assert not prepare(changed, output)
        assert output.read_bytes() == changed
