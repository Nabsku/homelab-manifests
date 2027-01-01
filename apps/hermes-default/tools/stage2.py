"""Prepare reviewed startup overrides for the rootless Kata gateway."""

import hashlib
import subprocess
import sys
from pathlib import Path

HOOK = Path("/opt/hermes/docker/stage2-hook.sh")
REVIEWED = "4d4975d00804bf53036ce6863e6b9c703bbeb600fb889161bafd132c274d62c2"
LOOP = b"for sub in profiles cron installs cache/uv platforms/pairing pairing; do"

ADAPTER = Path("/opt/hermes/plugins/platforms/telegram/adapter.py")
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


BOOTSTRAP = Path("/opt/hermes/gateway/run_bootstrap.py")


def unique(source: bytes, *anchors: bytes) -> bool:
    return all(source.count(anchor) == 1 for anchor in anchors)


def prepare_adapter(source: bytes) -> bytes:
    if b"_short_poll_generation" in source or not unique(
        source, START, SEND, b"schedule_verifier: bool = True)",
        b"                generation = _POLLING_GENERATION_CONTEXT.get()\n" + SEND
        + b"                adapter._observe_polling_request_result(self, generation, result)\n",
    ):
        return source
    # Only the strict cold-start path disables the background progress verifier.
    arm = b"        self._short_poll_generation = None if schedule_verifier else generation\n"
    return source.replace(START, arm + START).replace(SEND, FIRST_POLL + SEND)


RECONCILE = BOOTSTRAP.with_name("run_platform_reconcile.py")
HEAD_START = b"_RECOVERY_HEAD_START_SECS = 5.0\n"
SYNC = b"# --- Sync bundled skills ---"
AFTER_SYNC = b"# --- Check the pinned Chromium binary ---"


def prepare_recovery(source: bytes, bootstrap: bytes) -> bytes:
    # Keep upstream recovery and late platform reconciliation, not its five-second head start.
    if not unique(
        bootstrap, b"await recover_plugins_for_start(skip=sessions_only)",
        b"start_recovered_platforms(runner, _plugin_recovery)",
    ) or not unique(
        source, HEAD_START, b"await asyncio.wait({recovery}, timeout=_RECOVERY_HEAD_START_SECS)",
        b"return False, recovery", b"recovery.add_done_callback(_done)",
    ):
        return source
    return source.replace(HEAD_START, b"_RECOVERY_HEAD_START_SECS = 0\n")


def prepare(source: bytes, destination: Path, bootstrap: bytes) -> bool:
    matched = hashlib.sha256(source).hexdigest() == REVIEWED and source.count(LOOP) == 1
    if matched:
        source = source.replace(LOOP, LOOP.replace(b" installs cache/uv", b""))
        # Keep the shell sync unless the gateway still syncs during startup.
        if unique(source, SYNC, AFTER_SYNC) and unique(
            bootstrap, b"        sync_skills(quiet=True)\n\n    _best_effort(_sync_skills)",
            b"        _start_gateway_configure_logging(verbosity)\n",
        ):
            source = source[:source.index(SYNC)] + source[source.index(AFTER_SYNC):]
    else:
        print("Unrecognized Hermes stage2 hook; keeping upstream ownership checks", file=sys.stderr)
    destination.write_bytes(source)
    destination.chmod(0o755)
    return matched


if __name__ == "__main__":
    output = Path(sys.argv[1]) / HOOK.name
    original = HOOK.read_bytes()
    bootstrap = BOOTSTRAP.read_bytes()
    applied = prepare(original, output, bootstrap)
    reconcile = RECONCILE.read_bytes()
    recovery = prepare_recovery(reconcile, bootstrap) if applied else reconcile
    if recovery == reconcile:
        print("Unrecognized startup sources; keeping plugin recovery head start", file=sys.stderr)
    (output.parent / RECONCILE.name).write_bytes(recovery)
    adapter = ADAPTER.read_bytes()
    patched = prepare_adapter(adapter)
    if patched == adapter:
        print("Unrecognized Telegram adapter; keeping upstream polling", file=sys.stderr)
    (output.parent / ADAPTER.name).write_bytes(patched)
    if sys.argv[2:] == ["--check"]:
        extra = b"\nUNRELATED_SETTING = True\n"
        assert prepare_adapter(adapter + extra) == patched + extra
        assert prepare_recovery(reconcile + extra, bootstrap + extra) == recovery + extra
        missing = adapter.replace(SEND, b"")
        assert prepare_adapter(missing) == missing
        assert prepare_adapter(adapter + START) == adapter + START
        assert patched != adapter, "Review the Telegram adapter or remove the first-poll override"
        if not applied:
            sys.exit("Review the updated hook or remove the workaround")
        launcher = Path("/etc/cont-init.d/01-hermes-setup").read_text()
        assert f"exec {HOOK}" in launcher.splitlines()
        assert recovery != reconcile, "Review the plugin recovery head start"
        assert prepare_recovery(reconcile, b"") == reconcile
        assert prepare_recovery(reconcile + HEAD_START, bootstrap) == reconcile + HEAD_START
        assert bootstrap.count(b"sync_skills(quiet=True)") == 1 and b"_best_effort(_sync_skills)" in bootstrap
        ownership_only = original.replace(b"cron installs cache/uv platforms", b"cron platforms", 1)
        assert SYNC not in output.read_bytes()
        assert b"skills_sync.py" not in output.read_bytes()
        assert output.read_bytes() == ownership_only.split(SYNC)[0] + ownership_only[ownership_only.index(AFTER_SYNC):]
        subprocess.run(["/bin/sh", "-n", str(output)], check=True)
        changed = original + b"\n# upstream change\n"
        fallback = output.with_suffix(".fallback")
        assert prepare(original, fallback, bootstrap.replace(b"_best_effort(_sync_skills)", b""))
        assert fallback.read_bytes() == ownership_only
        assert not prepare(changed, fallback, bootstrap)
        assert fallback.read_bytes() == changed
