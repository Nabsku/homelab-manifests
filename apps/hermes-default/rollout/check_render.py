"""Exercise the revision transformer with the repository's pinned Kustomize."""

import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

from rollout import revision


def changed(*paths: str) -> bool:
    base = os.environ.get("BASE")
    if not base or base == "HEAD":
        return False
    inputs = ("sandbox.yaml", "rollout/check_render.py", "kustomization.yaml", *paths)
    files = ["apps/hermes-default/" + p for p in inputs]
    return bool(subprocess.check_output(["git", "diff", "--name-only", base, "--", *files]))


def check_tools(installer: dict, data: dict) -> None:
    if not changed("image-cache.yaml", "tools-cache.yaml", "tools/mise.toml", "tools/mise.lock", "cilium-network-policy.yaml"):
        return
    with tempfile.TemporaryDirectory() as directory:
        config = Path(directory)
        config.chmod(0o755)
        for name in ("mise.toml", "mise.lock"):
            (config / name).write_text(data[name])
        env = [arg for var in installer["env"] for arg in ("--env", f"{var['name']}={var['value']}")]
        subprocess.run(
            ["docker", "run", "--rm", "--read-only", "--user", "10000:10000", "--cap-drop=ALL",
             "--tmpfs", "/tmp:mode=1777", "--tmpfs", "/tools:exec,mode=1777", "-v", f"{config}:/config:ro",
             "-w", "/config", *env, "--entrypoint", "/bin/sh", installer["image"], "-ec",
             'sh -ec "$1"; /tools/mise/installs/kubectl/latest/kubectl version --client; '
             '/tools/mise/installs/helm/latest/linux-amd64/helm version --short; '
             # A hit must not invoke mise; a corrupt binary must force a reinstall.
             'probe="mise() { exit 91; }; $1"; sh -ec "$probe"; '
             'bin=/tools/mise/installs/kubectl/latest/kubectl; chmod u+w "$bin"; truncate -s 0 "$bin"; '
             'if sh -ec "$probe"; then exit 1; else test "$?" = 91; fi', "check-tools", installer["args"][0]],
            check=True, timeout=180,
        )


def check_image(image: str, script: str, bytecode: str) -> None:
    if not changed("tools/stage2.py", "rollout/check_poll.py", "rollout/check_recovery.py", "tools/bytecode.py", "rollout/check_bytecode.py"):
        return
    print(f"Checking Hermes stage2 compatibility: {image}", flush=True)
    for source, probe, args in [
        (script, "check_poll.py", ["--check"]),
        (script, "check_recovery.py", ["--check"]),
        (bytecode, "check_bytecode.py", []),
    ]:
        subprocess.run(
            ["docker", "run", "--rm", "-i", "--network=none", "--read-only", "--tmpfs", "/stage2:mode=1777",
             "--env", "HOME=/stage2", "--env", "HERMES_HOME=/stage2", "--env", "TMPDIR=/stage2",
             "--env", f"IMAGE_DIGEST={image.split('@sha256:')[1]}",
             "--user", "10000:10000", "--cap-drop=ALL", "--entrypoint", "/opt/hermes/.venv/bin/python",
             image, "-IB", "-", "/stage2", *args],
            input=(source + "\n" + Path(__file__).with_name(probe).read_text()).encode(), check=True,
        )


def check_managed(image: str, data: dict) -> None:
    if not changed("config/live.yaml", "rollout/live.yaml", "config/config.yaml", "config/validate.py", "config/dependencies.py", "rollout/check_dependencies.py"):
        return
    with tempfile.TemporaryDirectory() as directory:
        config = Path(directory)
        config.chmod(0o755)
        policy = config / "config.yaml"
        policy.write_text(data["config.yaml"])
        policy.chmod(0o644)
        command = ["docker", "run", "--rm", "-i", "--network=none", "--read-only", "--tmpfs", "/stage2:mode=1777",
                   "--env", "HOME=/stage2", "--env", "HERMES_HOME=/stage2", "--env", "TMPDIR=/stage2",
                   "--user", "10000:10000", "--cap-drop=ALL", "-v", f"{config}:/etc/hermes:ro", "-w", "/opt/hermes",
                   "--entrypoint", "/opt/hermes/.venv/bin/python", image, "-B", "-"]
        probe = data["validate.py"].encode()
        subprocess.run(command, input=probe, check=True)
        (config / "dependencies.py").write_text(data["dependencies.py"])
        trial = Path(__file__).with_name("check_dependencies.py").read_bytes()
        subprocess.run([
            "docker", "run", "--rm", "-i", "--cap-drop=ALL", "--user", "10000:10000",
            "-v", f"{config}:/etc/hermes:ro", "-w", "/opt/hermes", "-e", "HOME=/tmp", "-e", "HERMES_HOME=/tmp",
            "-e", "HERMES_DISABLE_LAZY_INSTALLS=1", "--entrypoint", "/opt/hermes/.venv/bin/python", image, "-B", "-",
        ], input=trial, check=True, timeout=600)
        policy.write_text("mcp_servers: [")
        result = subprocess.run(command, input=probe, capture_output=True)
        assert result.returncode == 1 and b"load_managed_config" in result.stderr


def render(root: Path, *, smoke: bool = False, probes=()) -> str:
    data = subprocess.check_output(["kustomize", "build", str(root)])
    objects = json.loads(subprocess.check_output(["yq", "eval-all", "-o=json", "[.]", "-"], input=data))
    (sandbox,) = [obj for obj in objects if obj["kind"] == "Sandbox"]
    (job,) = [obj for obj in objects if obj["kind"] == "Job"]
    pod = sandbox["spec"]["podTemplate"]["spec"]
    assert "nodeName" not in pod and "nodeSelector" not in pod
    assert pod["affinity"]["nodeAffinity"] == {
        "preferredDuringSchedulingIgnoredDuringExecution": [{
            "weight": 100,
            "preference": {"matchExpressions": [{
                "key": "kubernetes.io/hostname", "operator": "In", "values": ["worker-kata-pve3"],
            }]},
        }],
    }
    observer = "hermes-default-observer"
    assert pod["serviceAccountName"] == observer and pod["automountServiceAccountToken"] is False
    containers = pod["initContainers"] + pod["containers"]
    mounts = [(c["name"], m) for c in containers for m in c.get("volumeMounts", [])]
    assert [name for name, m in mounts if m["name"] == "apiserver-identity"] == ["gateway"]
    for target, audience, owner in [
        ("monitoring", "vmauth.monitoring.svc", "gateway"),
        ("inference", "inference.envoy-gateway-system.svc", "iron-client"),
    ]:
        identity = f"{target}-identity"
        assert [(name, m["mountPath"], m["readOnly"]) for name, m in mounts if m["name"] == identity] == [
            (owner, f"/var/run/secrets/{target}", True),
        ]
        volume, = [v for v in pod["volumes"] if v["name"] == identity]
        assert volume["projected"]["sources"] == [{"serviceAccountToken": {
            "audience": audience, "expirationSeconds": 600, "path": "token",
        }}]
    preflight, = [c for c in containers if c["name"] == "preflight"]
    gateway, = [c for c in containers if c["name"] == "gateway"]
    assert [c["name"] for c in pod["initContainers"]] == ["prepare-tools", "preflight", "iron-client"]
    installer = pod["initContainers"][0]
    (cache,) = [obj for obj in objects if obj["kind"] == "DaemonSet"]
    template = cache["spec"]["template"]
    warm = template["spec"]
    assert template["metadata"]["labels"]["app.kubernetes.io/name"] == "hermes-image-cache"
    assert warm["runtimeClassName"] == pod["runtimeClassName"] == "kata"
    assert warm["nodeSelector"] == {"homelab.wahner.dev/runtime": "kata"}
    assert warm["tolerations"] == [{
        "key": "homelab.wahner.dev/runtime", "operator": "Equal", "value": "kata", "effect": "NoSchedule",
    }]
    assert warm["automountServiceAccountToken"] is False
    assert not warm.get("volumes") and not warm.get("serviceAccountName")
    cached = warm["initContainers"] + warm["containers"]
    assert {c["image"] for c in cached} == {c["image"] for c in containers}
    assert re.fullmatch(r"ghcr.io/jdx/mise:\d{4}\.\d+\.\d+-debian@sha256:[0-9a-f]{64}", installer["image"])
    for c in cached:
        assert c["imagePullPolicy"] == "IfNotPresent" and "@sha256:" in c["image"]
        assert not any(c.get(key) for key in ("volumeMounts", "env", "envFrom"))
        assert c["securityContext"]["readOnlyRootFilesystem"] is True
    if smoke and changed("image-cache.yaml"):
        for c in cached:
            command = c.get("command", [])
            flags = ["--entrypoint", command[0]] if command else []
            args = ["0"] if c["name"] == "gateway" else c["args"]
            subprocess.run(["docker", "run", "--rm", "--network=none", "--read-only", "--user", "10000:10000",
                            "--cap-drop=ALL", *flags, c["image"], *command[1:], *args], check=True, timeout=180)
    assert installer["command"] == ["/bin/sh", "-ec"] and "mise install --locked" in installer["args"][0]
    assert {"name": "tools", "persistentVolumeClaim": {"claimName": "tools"}} in pod["volumes"]
    assert any(o["kind"] == "PersistentVolumeClaim" and o["metadata"]["name"] == "tools" for o in objects)
    binaries = [m for name, m in mounts if name == "gateway" and m["name"] == "tools"]
    assert len(binaries) == 5 and all(m["readOnly"] and "/tools/" + m["subPath"] in installer["args"][0]
                                      for m in binaries)
    assert {m["name"] for m in installer["volumeMounts"]} == {"tools", "tools-config", "tools-tmp"}
    assert {"name": "tools", "mountPath": "/usr/local/bin/kubectl", "readOnly": True,
            "subPath": "mise/installs/kubectl/latest/kubectl"} in gateway["volumeMounts"]
    assert {"name": "tools", "mountPath": "/usr/local/bin/helm", "readOnly": True,
            "subPath": "mise/installs/helm/latest/linux-amd64/helm"} in gateway["volumeMounts"]
    assert {"name": "runtime", "mountPath": "/mnt"} in preflight["volumeMounts"]
    assert {"name": "runtime", "mountPath": "/run", "subPath": "private"} in gateway["volumeMounts"]
    policy, = [o for o in objects if o["kind"] == "CiliumNetworkPolicy" and o["metadata"]["name"] == "hermes-gateway"]
    rules = policy["spec"]["egress"]
    search_host = "searxng.web-tools.svc.cluster.local"
    assert [env for env in gateway["env"] if env["name"] == "SEARXNG_URL"] == [
        {"name": "SEARXNG_URL", "value": f"http://{search_host}:8080"},
    ]
    search, = [rule for rule in rules if any(
        endpoint["matchLabels"].get("k8s:io.kubernetes.pod.namespace") == "web-tools"
        for endpoint in rule.get("toEndpoints", [])
    )]
    assert search == {
        "toEndpoints": [{"matchLabels": {
            "k8s:io.kubernetes.pod.namespace": "web-tools",
            "app.kubernetes.io/name": "web-tools",
            "app.kubernetes.io/component": "searxng",
        }}],
        "toPorts": [{
            "ports": [{"port": "8080", "protocol": "TCP"}],
            "rules": {"http": [{"method": "GET", "path": r"^/search(\?.*)?$"}]},
        }],
    }
    inference, = [rule for rule in rules if any(
        endpoint["matchLabels"].get("gateway.envoyproxy.io/owning-gateway-name") == "inference"
        for endpoint in rule.get("toEndpoints", [])
    )]
    assert inference["toPorts"] == [{
        "ports": [{"port": "10443", "protocol": "TCP"}],
        "serverNames": ["inference.apps.homeops.wahner.dev"],
    }]
    hosts = {
        "dl.k8s.io", "cdn.dl.k8s.io", "get.helm.sh", "charts.jetstack.io", "quay.io", "cdn.quay.io",
        "cdn01.quay.io", "cdn02.quay.io", "cdn03.quay.io", "cdn04.quay.io", "cdn05.quay.io", "cdn06.quay.io",
    }
    dns_only = {search_host, "iron-proxy.iron-proxy.svc.cluster.local", "vmauth.monitoring.svc.cluster.local",
                "inference.envoy-gateway-system.svc.cluster.local", "executor.apps.homeops.wahner.dev"}
    external = {}
    for rule in rules:
        if "toFQDNs" not in rule:
            continue
        port, = rule["toPorts"]
        target, = port["ports"]
        number = target["port"]
        assert target == {"port": number, "protocol": "TCP"} and number not in external
        names = set(port["serverNames"])
        assert names and len(names) == len(port["serverNames"]) and names.isdisjoint(dns_only)
        assert all(name and "*" not in name for name in names)
        assert len(rule["toFQDNs"]) == len(names) and all({"matchName": name} in rule["toFQDNs"] for name in names), number
        external[number] = names
    assert set(external) == {"443", "993"} and hosts <= external["443"]
    assert external["443"].isdisjoint(external["993"])
    dns = [d for rule in rules for port in rule.get("toPorts", []) for d in port.get("rules", {}).get("dns", [])]
    expected_dns = dns_only | external["443"] | external["993"]
    assert len(dns) == len(expected_dns) and all({"matchName": name} in dns for name in expected_dns)
    assert preflight["image"] == gateway["image"]
    digest = gateway["image"].split("@sha256:")[1]
    for container in (preflight, gateway):
        values = {e["name"]: e.get("value") for e in container["env"]}
        assert values["IMAGE_DIGEST"] == digest and values["PYTHONDONTWRITEBYTECODE"] == "1"
    assert values["PYTHONPYCACHEPREFIX"] == "/bytecode/v1-$(IMAGE_DIGEST)"
    assert [(name, m.get("readOnly", False)) for name, m in mounts
            if m["name"] == "state" and m.get("subPath") == "hermes-bytecode" and m["mountPath"] == "/bytecode"] == [
        ("preflight", False), ("gateway", True),
    ]
    assert all(m.get("subPath") in {"hermes-home", "hermes-bytecode"} for _, m in mounts if m["name"] == "state")
    assert "/opt/hermes/.venv/bin/python -IB /config/bytecode.py /bytecode" in preflight["args"][0]
    assert pod["securityContext"]["runAsUser"] == 10000
    assert {"name": "stage2", "emptyDir": {}} in pod["volumes"]
    assert [(name, m) for name, m in mounts if m["name"] == "stage2"] == [
        ("preflight", {"name": "stage2", "mountPath": "/stage2"}),
        ("gateway", {"name": "stage2", "mountPath": "/opt/hermes/docker/stage2-hook.sh",
                     "subPath": "stage2-hook.sh", "readOnly": True}),
        ("gateway", {"name": "stage2", "mountPath": "/opt/hermes/plugins/platforms/telegram/adapter.py",
                     "subPath": "adapter.py", "readOnly": True}),
        ("gateway", {"name": "stage2", "mountPath": "/opt/hermes/gateway/run_platform_reconcile.py",
                     "subPath": "run_platform_reconcile.py", "readOnly": True}),
    ]
    assert {"name": "tools-config", "mountPath": "/config/stage2.py", "subPath": "stage2.py",
            "readOnly": True} in preflight["volumeMounts"]
    assert "/opt/hermes/.venv/bin/python -I /config/stage2.py /stage2" in preflight["args"][0]
    assert {"name": "tools-config", "configMap": {"name": "hermes-tools"}} in pod["volumes"]
    tools, = [obj for obj in objects if obj["kind"] == "ConfigMap" and obj["metadata"]["name"] == "hermes-tools"]
    assert tools["data"]["monitor"] == (root / "tools/monitor.py").read_text()
    assert [(name, m) for name, m in mounts if m["name"] == "monitoring-trust"] == [
        ("gateway", {"name": "monitoring-trust", "mountPath": "/var/run/monitoring-trust", "readOnly": True}),
    ]
    trust, = [v for v in pod["volumes"] if v["name"] == "monitoring-trust"]
    assert trust["configMap"] == {"name": "monitoring-trust", "optional": True,
                                  "items": [{"key": "ca.crt", "path": "ca.crt"}]}
    cli, = [v for v in pod["volumes"] if v["name"] == "github-tools"]
    assert cli["configMap"]["name"] == "hermes-tools"
    assert {"key": "monitor", "path": "monitor", "mode": 365} in cli["configMap"]["items"]
    assert [(name, m) for name, m in mounts if m.get("subPath") == "monitor"] == [
        ("gateway", {"name": "github-tools", "mountPath": "/usr/local/bin/monitor",
                     "subPath": "monitor", "readOnly": True}),
    ]
    script = tools["data"]["stage2.py"]
    assert script == (root / "tools/stage2.py").read_text()
    managed, = [v for v in pod["volumes"] if v["name"] == "managed-config"]
    config_name = managed["configMap"]["name"]
    assert config_name == revision(pod)
    config, = [o for o in objects if o["kind"] == "ConfigMap" and o["metadata"]["name"] == config_name]
    assert {item["path"]: item["key"] for item in managed["configMap"]["items"]} == {
        k: k for k in ("config.yaml", "validate.py", "dependencies.py")
    }
    assert all(obj["kind"] != "HermesSettings" for obj in objects)
    settings = json.loads(subprocess.check_output(["yq", "-o=json", ".", str(root / "config/live.yaml")]))
    effort = settings["agent"]["reasoning_effort"]
    cleanup = settings["display"]["cleanup_progress"]
    assert effort in {"low", "medium", "high"} and isinstance(cleanup, bool)
    assert set(settings["agent"]) == {"reasoning_effort"}
    assert set(settings["display"]) == {"cleanup_progress"}
    expected = (root / "config/config.yaml").read_text()
    expected = expected.replace("$(REASONING_EFFORT)", effort).replace("$(CLEANUP_PROGRESS)", json.dumps(cleanup))
    actual = config["data"]["config.yaml"]
    assert "$(" not in actual
    policy_doc = json.loads(subprocess.check_output(["yq", "-o=json", ".", "-"], input=actual.encode()))
    assert policy_doc == json.loads(subprocess.check_output(["yq", "-o=json", ".", "-"], input=expected.encode()))
    assert policy_doc["agent"]["reasoning_effort"] == effort
    assert policy_doc["display"]["cleanup_progress"] is cleanup
    for container in (preflight, gateway):
        assert {"name": "managed-config", "mountPath": "/etc/hermes", "readOnly": True} in container["volumeMounts"]
    assert '"$py" -B - < /etc/hermes/validate.py' in preflight["args"][0]
    assert '"$py" -B - < /etc/hermes/dependencies.py' in preflight["args"][0]
    if smoke and changed("tools/iron.yaml", "tools/inference-sds.yaml"):
        sidecar, = [c for c in containers if c["name"] == "iron-client"]
        subprocess.run([
            "docker", "run", "--rm", "--network=none", "--read-only", "--user", "10000:10000", "--cap-drop=ALL",
            "-v", f"{root / 'tools'}:/config:ro", "-v", "/etc/ssl/certs/ca-certificates.crt:/etc/iron/ca.crt:ro",
            sidecar["image"], "--mode", "validate", *sidecar["args"],
        ], check=True)
    if smoke:
        check_managed(gateway["image"], config["data"])
        check_tools(installer, tools["data"])
        check_image(gateway["image"], script, tools["data"]["bytecode.py"])
    bindings = [obj for obj in objects if obj["kind"] == "ClusterRoleBinding"]
    assert sorted(b["roleRef"]["name"] for b in bindings) == [observer, "view"]
    for binding in bindings:
        assert binding["subjects"] == [{"kind": "ServiceAccount", "name": observer, "namespace": "hermes-default"}]
    (role,) = [obj for obj in objects if obj["kind"] == "ClusterRole"]
    assert role["metadata"]["name"] == observer and "aggregationRule" not in role
    assert "rbac.authorization.k8s.io/aggregate-to-view" not in role["metadata"].get("labels", {})
    admission = "admissionregistration.k8s.io"
    assert [rule for rule in role["rules"] if admission in rule["apiGroups"]] == [{
        "apiGroups": [admission],
        "resources": ["validatingadmissionpolicies", "validatingadmissionpolicybindings"],
        "verbs": ["get", "list"],
    }]
    for rule in role["rules"]:
        if admission not in rule["apiGroups"]:
            assert set(rule["verbs"]) == {"get", "list", "watch"}
        assert "nonResourceURLs" not in rule and "*" not in rule["apiGroups"]
        for resource in rule["resources"]:
            assert "/" not in resource and "*" not in resource and resource != "secrets"
    name = revision(pod)
    env = job["spec"]["template"]["spec"]["containers"][0]["env"]
    assert name and re.fullmatch(r"hermes-revision-[a-z0-9]{10}", name)
    assert env == [{"name": "HERMES_REVISION", "value": name}]
    for path in probes:
        key = "monitor" if path.name == "monitor.py" else path.name
        assert config["data"].get(key, "").endswith(f"# probe:{path.relative_to(root)}\n"), path
    return name


with tempfile.TemporaryDirectory() as directory:
    app = shutil.copytree(Path(__file__).resolve().parents[1], Path(directory) / "app")
    baseline = render(app, smoke=True)
    live = app / "config/live.yaml"
    original_settings = live.read_text()
    alternate = "low" if "reasoning_effort: high" in original_settings else "high"
    cleanup = "false" if "cleanup_progress: true" in original_settings else "true"
    effort_only = re.sub(r"reasoning_effort: \w+", f"reasoning_effort: {alternate}", original_settings)
    cleanup_only = re.sub(r"cleanup_progress: \w+", f"cleanup_progress: {cleanup}", original_settings)
    assert original_settings not in (effort_only, cleanup_only)
    for settings in (effort_only, cleanup_only):
        live.write_text(settings)
        assert render(app) == baseline
    policy = app / "config/config.yaml"
    original_policy = policy.read_text()
    policy.write_text(original_policy.replace("allow_tool_override: false", "allow_tool_override: true"))
    assert render(app) != baseline  # A mixed change cannot reach the old Pod.
    policy.write_text(original_policy + "\nunknown: true\n")
    assert render(app) != baseline
    policy.write_text(original_policy)
    live.write_text(original_settings)
    assert render(app) == baseline
    cache = app / "image-cache.yaml"
    original_cache = cache.read_text()
    updated = re.sub(r"(ghcr.io/jdx/mise:.*@sha256:)[a-f0-9]{64}", r"\g<1>" + "a" * 64, original_cache)
    assert updated != original_cache
    cache.write_text(updated)
    assert render(app) == baseline
    cache.write_text(original_cache)
    policy = app / "network-policy.yaml"
    policy.write_bytes(policy.read_bytes() + b"\n")
    assert render(app) == baseline
    cold = {app / "sandbox.yaml", *(app / "config").iterdir(), *(app / "tools").iterdir()} - {live}
    for path in cold:
        with path.open("ab") as f:
            f.write(f"\n# probe:{path.relative_to(app)}\n".encode())
    assert render(app, probes=cold) != baseline
