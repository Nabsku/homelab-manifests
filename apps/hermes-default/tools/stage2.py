"""Prepare reviewed startup overrides for the rootless Kata gateway."""

import hashlib
import subprocess
import sys
from pathlib import Path

HOOK = Path("/opt/hermes/docker/stage2-hook.sh")
REVIEWED = "4d4975d00804bf53036ce6863e6b9c703bbeb600fb889161bafd132c274d62c2"
LOOP = b"for sub in profiles cron installs cache/uv platforms/pairing pairing; do"

ADAPTER = Path("/opt/hermes/plugins/platforms/telegram/adapter.py")
ADAPTER_SHA = "8d7b2d590f2701dc8aa9fc0d20df8e12f3de9e154d936a76dc9f411b4103a36e"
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
BOOTSTRAP_SHA = "a65cf4f811e9d12a28591c270cf49f26609fa45165d0c0c8463655d1f10f9bc1"
# End-of-phase checkpoints in the reviewed bootstrap. No arguments or profile data.
CHECKPOINTS = {
    1013: "entry", 1067: "environment", 1071: "fingerprint", 1075: "platform_baseline",
    1076: "config", 1080: "environment_probe", 1092: "host_attach", 1117: "ownership",
    195: "skills_sync", 199: "logging", 211: "security_audit", 1127: "plugin_recovery",
    1132: "store_pin", 1134: "runner_init", 1139: "runtime_init", 1189: "control_socket",
    1194: "host_record", 891: "runtime_api", 926: "ledger_keepalive", 928: "stop_preload",
    948: "runner_start", 1215: "ready",
}
TIMER = b'''

_boot_last = None


def _boot_mark(phase):
    global _boot_last
    now = time.monotonic_ns()
    elapsed = 0 if _boot_last is None else (now - _boot_last) // 1_000_000
    _boot_last = now
    try:
        print(f"[gateway-boot] through={phase} delta_ms={elapsed}", file=sys.stderr, flush=True)
    except (OSError, ValueError):
        pass
'''


def prepare_bootstrap(source: bytes) -> bytes:
    if hashlib.sha256(source).hexdigest() != BOOTSTRAP_SHA:
        return source
    lines = source.splitlines(keepends=True)
    for number, phase in CHECKPOINTS.items():
        line = lines[number - 1]
        indent = line[:len(line) - len(line.lstrip())]
        lines[number - 1] += indent + f'_boot_mark("{phase}")\n'.encode()
    # Outside the discovery exception handler, including when a provider fails.
    start = next(n for n, phase in CHECKPOINTS.items() if phase == "runner_start") - 1
    lines[start] = b'        _boot_mark("mcp_discovery")\n' + lines[start]
    return b"".join(lines) + TIMER


def prepare_adapter(source: bytes) -> bytes:
    if hashlib.sha256(source).hexdigest() != ADAPTER_SHA or source.count(START) != 1 or source.count(SEND) != 1:
        return source
    # Only the strict cold-start path disables the background progress verifier.
    arm = b"        self._short_poll_generation = None if schedule_verifier else generation\n"
    return source.replace(START, arm + START).replace(SEND, FIRST_POLL + SEND)


RECONCILE = BOOTSTRAP.with_name("run_platform_reconcile.py")
RECONCILE_SHA = "2429e6416d58fa03ba234c6d2e25a8d002026400a30a1d882a4b45f45d5f4584"
HEAD_START = b"_RECOVERY_HEAD_START_SECS = 5.0\n"
SYNC = b"# --- Sync bundled skills ---"
AFTER_SYNC = b"# --- Check the pinned Chromium binary ---"


def prepare_recovery(source: bytes) -> bytes:
    # Keep upstream recovery and late platform reconciliation, not its five-second head start.
    if hashlib.sha256(source).hexdigest() != RECONCILE_SHA or source.count(HEAD_START) != 1:
        return source
    return source.replace(HEAD_START, b"_RECOVERY_HEAD_START_SECS = 0\n")


# Preflight owns plugin selection. A second, profile-only refresh drops managed plugins.
REFRESH = b'print("[stage2] dependency environment:", refresh_dependencies(root))\n'
DEFAULTS = b"# --- Ensure default catalog plugins are installed before services start ---"
AUTH = b"# auth.json: bootstrap from env on first boot only."


def prepare(source: bytes, destination: Path, bootstrap: bytes) -> bool:
    matched = hashlib.sha256(source).hexdigest() == REVIEWED and source.count(LOOP) == 1
    if matched:
        source = source.replace(REFRESH, b"", 1)
        source = source[:source.index(DEFAULTS)] + source[source.index(AUTH):]
        source = source.replace(LOOP, LOOP.replace(b" installs cache/uv", b""))
        # Only the reviewed gateway is known to run sync_skills itself before connecting.
        if hashlib.sha256(bootstrap).hexdigest() == BOOTSTRAP_SHA and source.count(SYNC) == source.count(AFTER_SYNC) == 1:
            source = source[:source.index(SYNC)] + source[source.index(AFTER_SYNC):]
    else:
        print("Unrecognized Hermes stage2 hook", file=sys.stderr)
    destination.write_bytes(source)
    destination.chmod(0o755)
    return matched


if __name__ == "__main__":
    output = Path(sys.argv[1]) / HOOK.name
    original = HOOK.read_bytes()
    bootstrap = BOOTSTRAP.read_bytes()
    applied = prepare(original, output, bootstrap)
    if not applied:
        sys.exit("Review stage2 before allowing a second dependency refresh")
    timed = prepare_bootstrap(bootstrap)
    reconcile = RECONCILE.read_bytes()
    recovery = prepare_recovery(reconcile) if applied and timed != bootstrap else reconcile
    if recovery == reconcile:
        print("Unrecognized startup sources; keeping plugin recovery head start", file=sys.stderr)
    (output.parent / RECONCILE.name).write_bytes(recovery)
    if timed == bootstrap:
        print("Unrecognized gateway bootstrap; skipping timings", file=sys.stderr)
    (output.parent / BOOTSTRAP.name).write_bytes(timed)
    adapter = ADAPTER.read_bytes()
    patched = prepare_adapter(adapter)
    if patched == adapter:
        print("Unrecognized Telegram adapter; keeping upstream polling", file=sys.stderr)
    (output.parent / ADAPTER.name).write_bytes(patched)
    if sys.argv[2:] == ["--check"]:
        assert timed != bootstrap, "Review or remove the startup timing checkpoints"
        assert prepare_bootstrap(bootstrap + b"\n") == bootstrap + b"\n"
        compile(timed, str(BOOTSTRAP), "exec")
        # Removing only the diagnostic statements must recover upstream byte-for-byte.
        clean = b"".join(line for line in timed.removesuffix(TIMER).splitlines(keepends=True)
                         if not line.lstrip().startswith(b'_boot_mark("'))
        assert clean == bootstrap
        assert timed.count(b'_boot_mark("mcp_discovery")\n        success = await runner.start()') == 1
        assert patched != adapter, "Review the Telegram adapter or remove the first-poll override"
        assert prepare_adapter(adapter + b"\n") == adapter + b"\n"
        launcher = Path("/etc/cont-init.d/01-hermes-setup").read_text()
        assert f"exec {HOOK}" in launcher.splitlines()
        assert recovery != reconcile, "Review the plugin recovery head start"
        assert prepare_recovery(reconcile + b"\n") == reconcile + b"\n"
        assert bootstrap.count(b"sync_skills(quiet=True)") == 1 and b"_best_effort(_sync_skills)" in bootstrap
        expected = original.replace(b"cron installs cache/uv platforms", b"cron platforms", 1)
        expected = expected.replace(REFRESH, b"", 1)
        expected = expected[:expected.index(DEFAULTS)] + expected[expected.index(AUTH):]
        assert b"refresh_dependencies(root)" not in output.read_bytes()
        assert b"default_plugins ensure" not in output.read_bytes()
        assert b"collect_generations(root, min_age_seconds=0)" in output.read_bytes()
        assert SYNC not in output.read_bytes()
        assert b"skills_sync.py" not in output.read_bytes()
        assert output.read_bytes() == expected.split(SYNC)[0] + expected[expected.index(AFTER_SYNC):]
        subprocess.run(["/bin/sh", "-n", str(output)], check=True)
        changed = original + b"\n# upstream change\n"
        fallback = output.with_suffix(".fallback")
        assert prepare(original, fallback, bootstrap + b"\n")
        assert fallback.read_bytes() == expected
        assert not prepare(changed, fallback, bootstrap)
        assert fallback.read_bytes() == changed
