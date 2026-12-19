"""Provision a disposable Talos lab and optionally replay an enrolled upgrade."""

import argparse
import base64
import ipaddress
import json
import math
import os
import secrets
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from collections.abc import Callable, Iterable
from contextlib import ExitStack
from decimal import Decimal
from pathlib import Path
from types import FrameType
from typing import NamedTuple, TypeVar

from commands import read, run
from promotion import Promotion, select

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
NAME = "talos-" + secrets.token_hex(6)
OWNER = f"lab-run={NAME}"
CAPH = f"caph-cluster-{NAME}=owned"
API = "proof-api.default.svc.cluster.local"
TOKEN: str
# Allow for cold image pulls and reconciliation beyond the observed four-minute run.
WAIT = 300
# One window for the image, one for cluster verification, then a teardown grace window.
RUN_BUDGET = 2 * WAIT
# Storage, three controller rollouts and four Chainsaw checks each allow three minutes.
REPLAY_BUDGET = 8 * 180
POLL = 3
T = TypeVar("T")


class Server(NamedTuple):
    id: int
    name: str
    ip: str


def cloud(*args: str, data: bytes | None = None) -> bytes:
    return read("hcloud", "--quiet", "--config", "cli.toml", *args,
                env={**os.environ, "HCLOUD_TOKEN": TOKEN}, data=data)


def resources(kind: str, *flags: str) -> list[dict[str, object]]:
    items = json.loads(cloud(kind, "list", "-o", "json", *flags))
    if not isinstance(items, list) or not all(isinstance(item, dict) for item in items):
        raise ValueError(f"Invalid {kind} inventory")
    return items


def resource_id(item: dict[str, object]) -> int:
    value = item["id"]
    if type(value) is not int or value <= 0:
        raise ValueError("Invalid cloud resource ID")
    return value


def cheapest_available(catalog: Iterable[dict[str, object]], preferred: str, alternative: str) -> str:
    rates: dict[str, Decimal] = {}
    for server in catalog:
        name = server["name"]
        if not isinstance(name, str) or name not in (preferred, alternative) or server["deprecated"]:
            continue
        locations, prices = server["locations"], server["prices"]
        if not isinstance(locations, list) or not isinstance(prices, list):
            raise TypeError("Invalid server type catalog")
        if not any(loc["name"] == "fsn1" and loc["available"] is True for loc in locations):
            continue
        price, = (p for p in prices if p["location"] == "fsn1")
        rate = Decimal(price["price_hourly"]["net"])
        if not rate.is_finite() or rate < 0:
            raise ValueError("Invalid hourly rate")
        rates[name] = rate
    if not rates:
        raise RuntimeError(f"Neither {preferred} nor {alternative} available in fsn1; retry when capacity returns")
    return min(rates, key=lambda name: (rates[name], name != preferred))


def check_empty() -> None:
    for kind in ("server", "primary-ip", "firewall", "ssh-key", "image", "load-balancer", "network",
                 "placement-group", "volume", "floating-ip"):
        items = resources(kind, *(["--type", "snapshot"] if kind == "image" else []))
        if items:
            raise RuntimeError(f"Expected empty staging project: found {len(items)} {kind} entries")


def volume_detached(volume_id: int, name: str) -> bool:
    volume = json.loads(cloud("volume", "describe", str(volume_id), "-o", "json"))
    if (volume["id"] != volume_id or volume["name"] != name
            or volume["labels"].get("lab-run") != name):
        raise RuntimeError(f"Ownership mismatch: volume {volume_id}")
    return volume["server"] is None


def cleanup_cloud(name: str) -> None:
    print(f"Checking resources for {name}", flush=True)
    owner = f"lab-run={name}"
    # Keep the firewall and expiry marker until their dependants are gone.
    # On a partial failure the next sweep must still discover the run.
    for kind, selector in (("server", f"caph-cluster-{name}=owned"), ("server", owner),
                           ("volume", owner), ("image", owner), ("firewall", owner), ("ssh-key", owner)):
        if kind == "ssh-key":
            # Keep the lease discoverable while auto-delete addresses are still releasing.
            until("primary IP release", lambda: not resources("primary-ip"))
        for item in resources(kind, "--selector", selector):
            key, value = selector.split("=")
            labels, item_id = item["labels"], resource_id(item)
            if not isinstance(labels, dict) or labels.get(key) != value:
                raise RuntimeError(f"Ownership mismatch: {kind} {item_id}")
            if kind == "volume":
                until(f"volume {item_id} detachment", lambda uid=item_id: volume_detached(uid, name))
            print(f"Removing {kind} {item_id}", flush=True)
            cloud(kind, "delete", str(item_id))
    check_empty()
    print("Cloud inventory empty", flush=True)


def until(description: str, probe: Callable[[], T | None]) -> T:
    start = time.monotonic()
    while not (result := probe()):
        elapsed = time.monotonic() - start
        if elapsed >= WAIT:
            raise TimeoutError(f"{description}: {elapsed:.0f}s exceeded {WAIT}s; check connectivity and provider events")
        time.sleep(POLL)
    return result


def firewall_rules(source: ipaddress.IPv4Address, *ports: int) -> bytes:
    return json.dumps([{"direction": "in", "protocol": "tcp", "port": str(port),
                        "source_ips": [f"{source}/32"]} for port in ports]).encode()


def build_image(source: ipaddress.IPv4Address, expires: int, builder_type: str) -> int:
    print("Preparing Talos snapshot", flush=True)
    run("ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", NAME, "-f", "rescue")
    cloud("ssh-key", "create", "--name", NAME, "--label", OWNER,
          "--label", f"lab-expires={expires}", "--public-key-from-file", "rescue.pub")
    cloud("firewall", "create", "--name", NAME, "--label", OWNER, "--rules-file", "-",
          data=firewall_rules(source, 22))
    builder = NAME + "-builder"
    cloud("server", "create", "--name", builder, "--label", OWNER, "--type", builder_type,
          "--location", "fsn1", "--image", "debian-13", "--ssh-key", NAME,
          "--firewall", NAME, "--start-after-create=false")
    firewall_id = resource_id(json.loads(cloud("firewall", "describe", NAME, "-o", "json")))
    server = protected_server(OWNER, firewall_id)
    cloud("server", "enable-rescue", builder, "--ssh-key", NAME)
    cloud("server", "poweron", builder)
    addr = server.ip
    ssh = ["ssh", "-F", "/dev/null", "-i", "rescue", "-o", "IdentitiesOnly=yes",
           "-o", "BatchMode=yes", "-o", "UserKnownHostsFile=./known_hosts",
           "-o", "StrictHostKeyChecking=accept-new", "-o", "ConnectTimeout=5", f"root@{addr}"]
    until("rescue SSH", lambda: subprocess.run([*ssh, "true"], check=False, capture_output=True).returncode == 0)
    run(*ssh, f"bash -s -- {addr}", data=(HERE / "image.sh").read_bytes())
    cloud("server", "poweroff", builder)
    cloud("server", "create-image", builder, "--type", "snapshot", "--description", NAME,
          "--label", OWNER, "--label", f"caph-image-name={NAME}")
    cloud("server", "delete", builder)
    if resources("server"):
        raise RuntimeError("Builder not deleted; refusing to create a second server")
    cloud("firewall", "replace-rules", NAME, "--rules-file", "-", data=firewall_rules(source, 6443, 50000))
    cloud("firewall", "apply-to-resource", NAME, "--type", "label_selector", "--label-selector", CAPH)
    return firewall_id


def protected_server(selector: str, firewall_id: int) -> Server:
    # A running VM may still have a pending label-based firewall attachment.
    def applied() -> Server | None:
        server, = resources("server", "--selector", selector)
        key, value = selector.split("=")
        labels, name, net = server["labels"], server["name"], server["public_net"]
        if not isinstance(labels, dict) or labels.get(key) != value or not isinstance(name, str) or not name:
            raise RuntimeError("Unexpected server ownership or name")
        if not isinstance(net, dict):
            raise TypeError("Invalid server network")
        if any(f["id"] == firewall_id and f["status"] == "applied" for f in net["firewalls"]):
            return Server(resource_id(server), name, str(ipaddress.IPv4Address(net["ipv4"]["ip"])))
        return None

    return until(f"firewall {firewall_id} on {selector}", applied)


def cilium_bootstrap() -> bytes:
    # Use the same rendered bootstrap as the homelab, not a second Helm values file.
    directory = Path("platform/cilium/bootstrap")
    shutil.copytree(ROOT / directory, directory)
    # Detect the cloud NIC instead of binding to ens18. Only one operator can schedule.
    (directory / "kustomization.yaml").write_text(json.dumps({
        "resources": sorted(path.name for path in directory.glob("*.yaml")),
        "patches": [
            {"target": {"kind": "ConfigMap", "name": "cilium-config"},
             "patch": "- op: remove\n  path: /data/devices"},
            {"target": {"kind": "Deployment", "name": "cilium-operator"},
             "patch": "- op: replace\n  path: /spec/replicas\n  value: 1"},
        ],
    }))
    return read("kubectl", "kustomize", directory)


def management(storage: bool, node_type: str) -> bytes:
    run("kind", "create", "cluster", "--name", NAME, "--kubeconfig", os.environ["KUBECONFIG"])
    if read("kubectl", "config", "current-context").strip().decode() != f"kind-{NAME}":
        raise RuntimeError("Unexpected management context")
    Path("clusterctl.yaml").write_text("{}\n")
    run("clusterctl", "init", "--config", str(Path("clusterctl.yaml").resolve()),
        "--core", "cluster-api:v1.13.9", "--bootstrap", "talos:v0.6.13",
        "--control-plane", "talos:v0.5.14", "--infrastructure", "hetzner:v1.1.15",
        "--wait-providers")
    resources = ("service.yaml", "hetzner-cluster.yaml", "machine-template.yaml",
                 "control-plane.yaml", "cluster.yaml")
    manifest = "---\n".join((HERE / file).read_text() for file in resources)
    manifest = manifest.replace("RUN_NAME", NAME).replace("NODE_TYPE", node_type).encode()
    if storage:
        manifest = read("yq", """
            with(select(.kind == "TalosControlPlane").spec;
              .version as $version |
              .controlPlaneConfig.controlplane.strategicPatches +=
                (load("longhorn.yaml") | map(sub("KUBE_VERSION", $version))))
        """, "-", data=manifest, cwd=HERE)

    # One dry run can reach multiple webhooks before their providers start listening.
    webhooks = (
        b'failed calling webhook "default.taloscontrolplane.controlplane.cluster.x-k8s.io"',
        b'failed calling webhook "mutation.hetznercluster.infrastructure.cluster.x-k8s.io"',
        b'failed calling webhook "validation.hcloudmachinetemplate.infrastructure.x-k8s.io"',
    )

    def admitted() -> bool:
        result = subprocess.run(["kubectl", "create", "--dry-run=server", "-f", "-"],
                                check=False, input=manifest, stderr=subprocess.PIPE)
        sys.stderr.buffer.write(result.stderr)
        errors = [line for line in result.stderr.splitlines() if not line.startswith(b"Warning:")]
        if result.returncode and errors and all(
            line.endswith(b"connect: connection refused") and any(webhook in line for webhook in webhooks)
            for line in errors
        ):
            return False
        result.check_returncode()
        return True

    until("Talos and Hetzner admission webhooks", admitted)
    return manifest


def secret(name: str, key: str) -> bytes:
    return base64.b64decode(read("kubectl", "get", "secret", name, "-o", f"jsonpath={{.data.{key}}}"),
                            validate=True)


def check_policy(remote: list[str]) -> None:
    run(*remote, "create", "-f", HERE / "smoke.yaml")
    run(*remote, "wait", "--for=condition=Ready", "pod/staging-proof", f"--timeout={WAIT}s")

    def lookup() -> bytes:
        # A failed exec must not count as a policy denial.
        return read(*remote, "exec", "staging-proof", "--", "sh", "-c",
                    "nslookup kubernetes.default.svc.cluster.local >/dev/null 2>&1 "
                    "&& echo allowed || echo blocked").strip()

    def denied_packets() -> int:
        metrics = json.loads(read(*remote, "-n", "kube-system", "exec", "ds/cilium", "-c",
                                  "cilium-agent", "--", "cilium-dbg", "bpf", "metrics", "list", "-o", "json"))
        return sum(m["packets"] for m in metrics
                   if m["direction"] == "egress" and m["reason"] == "Policy denied by denylist")

    until("initial DNS", lambda: lookup() == b"allowed")
    before = denied_packets()
    run(*remote, "create", "-f", HERE / "deny.yaml")
    until("Cilium egress denial", lambda: lookup() == b"blocked" and denied_packets() > before)
    print(f"Cilium egress deny counter: {before} → {denied_packets()}", flush=True)
    run(*remote, "delete", "-f", HERE / "deny.yaml")
    until("DNS recovery", lambda: lookup() == b"allowed")
    print("Cilium DNS probe: allowed → blocked → allowed", flush=True)


def verify(firewall_id: int, cilium: bytes) -> Server:
    run("kubectl", "wait", "--for=create", f"secret/{NAME}-kubeconfig", f"--timeout={WAIT}s")
    machine, = json.loads(read("kubectl", "get", "machines", "-o", "json"))["items"]
    bootstrap = machine["metadata"]["name"] + "-bootstrap-data"
    run("kubectl", "wait", "--for=create", f"secret/{bootstrap}", f"--timeout={WAIT}s")
    run("talosctl", "validate", "--config", "/dev/stdin", "--mode", "cloud", data=secret(bootstrap, "value"))
    run("kubectl", "wait", "--for=jsonpath={.status.instanceState}=running", "hcloudmachines",
        "--all", f"--timeout={WAIT}s")
    server = protected_server(CAPH, firewall_id)
    ip = server.ip
    run("kubectl", "create", "-f", "-", data=json.dumps({
        "apiVersion": "discovery.k8s.io/v1", "kind": "EndpointSlice",
        "metadata": {"name": "proof-api", "labels": {"kubernetes.io/service-name": "proof-api"}},
        "addressType": "IPv4", "ports": [{"name": "https", "port": 6443, "protocol": "TCP"}],
        "endpoints": [{"addresses": [ip], "conditions": {"ready": True}}],
    }).encode())
    run("kubectl", "wait", "--for=condition=Available", f"taloscontrolplane/{NAME}", f"--timeout={WAIT}s")
    Path("remote").write_bytes(secret(NAME + "-kubeconfig", "value"))
    remote = ["kubectl", "--kubeconfig=remote", f"--server=https://{ip}:6443", f"--tls-server-name={API}"]
    node = "node/" + server.name
    run(*remote, "wait", "--for=create", node, f"--timeout={WAIT}s")
    # No in-cluster CCM: match the only node to the VM without giving it cloud credentials.
    provider = f"hcloud://{server.id}"
    run("kubectl", "wait", "--for=jsonpath={.spec.providerID}=" + provider,
        "machines", "--all", f"--timeout={WAIT}s")
    current = read(*remote, "get", node, "-o", "jsonpath={.spec.providerID}").decode()
    if current and current != provider:
        raise RuntimeError("Node has an unexpected provider ID")
    if not current:
        run(*remote, "patch", node, "--type=merge", "-p", json.dumps({"spec": {"providerID": provider}}))
    run(*remote, "apply", "--server-side", "-f", "-", data=cilium)
    system = [*remote, "-n", "kube-system"]
    for workload in ("ds/cilium", "ds/cilium-envoy", "deployment/cilium-operator", "deployment/coredns"):
        run(*system, "rollout", "status", workload, f"--timeout={WAIT}s")
    if read(*system, "get", "ds", "kube-proxy", "kube-flannel", "--ignore-not-found", "-o", "name"):
        raise RuntimeError("Unexpected kube-proxy or Flannel alongside Cilium")
    run(*system, "exec", "ds/cilium", "-c", "cilium-agent", "--", "cilium-dbg", "status", "--brief")
    run("kubectl", "wait", "--for=condition=Ready", "machines", "--all", f"--timeout={WAIT}s")
    run("kubectl", "wait", "--for=condition=Available", f"cluster/{NAME}", f"--timeout={WAIT}s")
    run(*remote, "get", "nodes")
    check_policy(remote)
    for item in json.loads(read(*remote, "get", "secrets", "-A", "-o", "json"))["items"]:
        if any(TOKEN.encode() in base64.b64decode(value) for value in item.get("data", {}).values()):
            raise RuntimeError("Cloud credential found in workload cluster")
    print("Ordinary pod scheduled, DNS passed, no cloud token in workload Secrets", flush=True)
    return server


def replay(server: Server, promotion: Promotion, storage: bool) -> None:
    app, images = promotion
    ip = server.ip
    # Chainsaw and its subprocesses need the same endpoint and TLS name as kubectl.
    config = json.loads(read("kubectl", "--kubeconfig=remote", "config", "view", "--minify", "--raw", "-o", "json"))
    cluster, = config["clusters"]
    cluster["cluster"].update({"server": f"https://{ip}:6443", "tls-server-name": API})
    kubeconfig = Path.cwd() / "remote"
    kubeconfig.write_text(json.dumps(config))
    env = {**os.environ, **images, "KUBECONFIG": str(kubeconfig)}
    node = server.name
    if storage:
        # 25 GiB of claims plus Longhorn's 25% free-space reserve and disk metadata.
        cloud("volume", "create", "--name", NAME, "--label", OWNER, "--size", "40",
              "--server", str(server.id), "--automount=false")
        volume = json.loads(cloud("volume", "describe", NAME, "-o", "json"))
        device = f"/dev/disk/by-id/scsi-0HC_Volume_{resource_id(volume)}"
        if (volume["labels"].get("lab-run") != NAME or volume["server"] != server.id
                or volume["linux_device"] != device):
            raise RuntimeError("Unexpected staging volume ownership, attachment or device")
        run("bash", HERE / "longhorn.sh", node, device, env=env)
    run(sys.executable, "-B", "tests/upgrade/replay.py", os.environ["BASE"], os.environ["CANDIDATE"], app, "rendered",
        kubeconfig, cwd=ROOT, env=env)


def failure_report(stage: str) -> None:
    # Never export object names, messages, annotations, credentials or arbitrary reason strings.
    report = Path(tempfile.mkdtemp()) / "failure.json"
    print(f"Failure evidence: {report}", flush=True)
    if output := os.getenv("GITHUB_OUTPUT"):
        with open(output, "a") as stream:
            print(f"failure={report}", file=stream)
    conditions: list[list[str]] = []
    warnings: list[list[str]] = []
    kinds = {"Cluster", "Machine", "HCloudMachine", "HetznerCluster", "TalosControlPlane", "TalosConfig"}
    types = {"Ready", "Available", "InfrastructureReady", "BootstrapReady", "ControlPlaneReady",
             "MachinesReady", "NodeHealthy", "Initialized", "ControlPlaneInitialized"}
    reasons = {"FailedCreate", "FailedScheduling", "FailedMount", "Failed", "BackOff", "ReconcileError",
               "FailedUpdate", "FailedDelete", "ProvisioningFailed", "FailedCreateServer"}
    unavailable: list[str] = []
    evidence = {"stage": stage, "conditions": conditions, "warnings": warnings, "unavailable": unavailable}
    report.write_text(json.dumps(evidence))
    if not Path(os.environ["KUBECONFIG"]).is_file():
        return
    controllers = "clusters,machines,hcloudmachines,hetznerclusters,taloscontrolplanes,talosconfigs"
    for resource in (controllers, "events"):
        start = time.monotonic()
        try:
            # Spend at most one readiness poll per query so diagnostics cannot stall teardown.
            result = subprocess.check_output(
                ["kubectl", "get", resource, "-A", "-o", "json"], stderr=subprocess.DEVNULL, timeout=POLL
            )
            for item in json.loads(result)["items"]:
                kind = item["kind"]
                if kind in kinds:
                    for condition in item.get("status", {}).get("conditions", []):
                        key, state = condition["type"], condition["status"]
                        if key in types and state in ("True", "False", "Unknown"):
                            conditions.append([kind, key, state])
                elif kind == "Event" and item["type"] == "Warning":
                    subject = item["involvedObject"]["kind"]
                    if subject in kinds or subject == "Pod":
                        reason = item.get("reason")
                        warnings.append([subject, reason if reason in reasons else "Other"])
        except (FileNotFoundError, subprocess.SubprocessError, ValueError, KeyError, TypeError) as error:
            unavailable.append(resource)
            elapsed = time.monotonic() - start
            print(f"{resource}: {type(error).__name__} after {elapsed:.1f}s (limit {POLL}s); "
                  "inspect the management API", file=sys.stderr)
    report.write_text(json.dumps(evidence))


def main(infra_only: bool) -> None:
    global TOKEN
    TOKEN = os.environ.pop("HCLOUD_TOKEN")
    started = time.monotonic()
    work_budget = RUN_BUDGET if infra_only else RUN_BUDGET + REPLAY_BUDGET
    total = work_budget + WAIT
    expires = math.ceil(time.time() + total)
    stage = "preflight"

    def timeout(signum: int, frame: FrameType | None) -> None:
        elapsed = time.monotonic() - started
        limit = total if stage == "teardown" else work_budget
        raise TimeoutError(f"{stage}: {elapsed:.1f}s reached {limit}s; inspect failure evidence and verify cleanup")

    def teardown(action: Callable[[], None]) -> None:
        remaining = started + total - time.monotonic()
        if remaining <= 0:
            raise TimeoutError(f"Teardown: {total - remaining:.1f}s exceeded {total}s overall; verify the independent sweep")
        signal.setitimer(signal.ITIMER_REAL, remaining)
        action()

    signal.signal(signal.SIGALRM, timeout)
    signal.setitimer(signal.ITIMER_REAL, work_budget)
    with ExitStack() as cleanup:
        cleanup.callback(signal.alarm, 0)
        try:
            promotion = None
            storage = False
            if not infra_only:
                promotion = select()
                if not promotion:
                    raise SystemExit("Expected an enrolled image-only promotion before provisioning")
                manifest = read("git", "show", f"{os.environ['BASE']}:{promotion.app}/manifest.yaml")
                storage = bool(read("yq", "-N", 'select(.kind == "PersistentVolumeClaim" or '
                                    '(.kind == "Cluster" and .spec.storage != null)) | .kind', "-", data=manifest))
            source = ipaddress.IPv4Address(read("curl", "-4fsS", "https://checkip.amazonaws.com").decode().strip())
            if not source.is_global:
                raise RuntimeError("Expected public IPv4 egress")
            print(f"Disposable Hetzner lab: {NAME}", flush=True)
            work = cleanup.enter_context(tempfile.TemporaryDirectory())
            os.chdir(work)
            os.environ["KUBECONFIG"] = str(Path(work) / "management")
            check_empty()
            catalog = resources("server-type")
            builder_type = cheapest_available(catalog, "cx23", "cpx22")
            # Leave room for SPDK and huge pages alongside the app.
            pair = ("cx43", "cpx42") if storage else ("cx33", "cpx32")
            node_type = cheapest_available(catalog, *pair)
            print(f"Selected fsn1 builder: {builder_type}, Talos node: {node_type}", flush=True)
            cilium = cilium_bootstrap()
            stage = "management"
            cleanup.callback(teardown, lambda: cleanup_cloud(NAME))
            cleanup.callback(teardown, lambda: run("kind", "delete", "cluster", "--name", NAME,
                                                    "--kubeconfig", os.environ["KUBECONFIG"]))
            manifest = management(storage, node_type)
            stage = "image"
            firewall_id = build_image(source, expires, builder_type)
            stage = "cluster"
            cleanup.callback(teardown, lambda: run("kubectl", "delete", "cluster", NAME,
                                                    "--ignore-not-found", f"--timeout={WAIT}s"))
            run("kubectl", "create", "-f", "-", data=manifest)
            if read("kubectl", "get", "hetznercluster", NAME, "-o",
                    "jsonpath={.spec.skipCreatingHetznerSecretInWorkloadCluster}") != b"true":
                raise RuntimeError("Workload secret propagation is not disabled")
            run("kubectl", "create", "secret", "generic", "proof-cloud",
                "--from-file=token=/dev/stdin", data=TOKEN.encode())
            server = verify(firewall_id, cilium)
            if promotion:
                stage = "replay"
                replay(server, promotion, storage)
        finally:
            signal.alarm(0)
            failed = stage
            stage = "teardown"
            if sys.exc_info()[0] and failed != "preflight":
                teardown(lambda: failure_report(failed))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--infra-only", action="store_true", help="verify Talos and Cilium without replaying an app")
    os.umask(0o077)
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    main(parser.parse_args().infra_only)
