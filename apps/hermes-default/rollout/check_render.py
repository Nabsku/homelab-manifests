"""Exercise the revision transformer with the repository's pinned Kustomize."""

import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from rollout import revision


def check_image(image: str, script: str) -> None:
    # Only pull the large image for PRs that can change the hook or its inputs.
    base = os.environ.get("BASE")
    if not base or base == "HEAD":
        return
    paths = ["apps/hermes-default/" + p for p in ("sandbox.yaml", "tools/stage2.py", "rollout/check_render.py", "rollout/check_poll.py", "kustomization.yaml")]
    if not subprocess.check_output(["git", "diff", "--name-only", base, "--", *paths]):
        return
    print(f"Checking Hermes stage2 compatibility: {image}", flush=True)
    subprocess.run(
        ["docker", "run", "--rm", "-i", "--network=none", "--read-only", "--tmpfs", "/stage2:mode=1777",
         "--env", "HOME=/stage2", "--env", "HERMES_HOME=/stage2", "--env", "TMPDIR=/stage2",
         "--user", "10000:10000", "--cap-drop=ALL", "--entrypoint", "/opt/hermes/.venv/bin/python",
         image, "-IB", "-", "/stage2", "--check"],
        input=(script + "\n" + Path(__file__).with_name("check_poll.py").read_text()).encode(), check=True,
    )


def render(root: Path, *, smoke: bool = False) -> str:
    data = subprocess.check_output(["kustomize", "build", str(root)])
    objects = json.loads(subprocess.check_output(["yq", "eval-all", "-o=json", "[.]", "-"], input=data))
    (sandbox,) = [obj for obj in objects if obj["kind"] == "Sandbox"]
    (job,) = [obj for obj in objects if obj["kind"] == "Job"]
    pod = sandbox["spec"]["podTemplate"]["spec"]
    observer = "hermes-default-observer"
    assert pod["serviceAccountName"] == observer and pod["automountServiceAccountToken"] is False
    containers = pod["initContainers"] + pod["containers"]
    mounts = [(c["name"], m) for c in containers for m in c.get("volumeMounts", [])]
    assert [name for name, m in mounts if m["name"] == "apiserver-identity"] == ["gateway"]
    preflight, = [c for c in containers if c["name"] == "preflight"]
    gateway, = [c for c in containers if c["name"] == "gateway"]
    assert preflight["image"] == gateway["image"]
    assert pod["securityContext"]["runAsUser"] == 10000
    assert {"name": "stage2", "emptyDir": {}} in pod["volumes"]
    assert [(name, m) for name, m in mounts if m["name"] == "stage2"] == [
        ("preflight", {"name": "stage2", "mountPath": "/stage2"}),
        ("gateway", {"name": "stage2", "mountPath": "/opt/hermes/docker/stage2-hook.sh",
                     "subPath": "stage2-hook.sh", "readOnly": True}),
        ("gateway", {"name": "stage2", "mountPath": "/opt/hermes/plugins/platforms/telegram/adapter.py",
                     "subPath": "adapter.py", "readOnly": True}),
    ]
    assert {"name": "tools-config", "mountPath": "/config/stage2.py", "subPath": "stage2.py",
            "readOnly": True} in preflight["volumeMounts"]
    assert "/opt/hermes/.venv/bin/python -I /config/stage2.py /stage2" in preflight["args"][0]
    assert {"name": "tools-config", "configMap": {"name": "hermes-tools"}} in pod["volumes"]
    tools, = [obj for obj in objects if obj["kind"] == "ConfigMap" and obj["metadata"]["name"] == "hermes-tools"]
    script = tools["data"]["stage2.py"]
    assert script == (root / "tools/stage2.py").read_text()
    if smoke:
        check_image(gateway["image"], script)
    bindings = [obj for obj in objects if obj["kind"] == "ClusterRoleBinding"]
    assert sorted(b["roleRef"]["name"] for b in bindings) == [observer, "view"]
    for binding in bindings:
        assert binding["subjects"] == [{"kind": "ServiceAccount", "name": observer, "namespace": "hermes-default"}]
    (role,) = [obj for obj in objects if obj["kind"] == "ClusterRole"]
    assert role["metadata"]["name"] == observer and "aggregationRule" not in role
    assert "rbac.authorization.k8s.io/aggregate-to-view" not in role["metadata"].get("labels", {})
    for rule in role["rules"]:
        assert set(rule["verbs"]) == {"get", "list", "watch"}
        assert "nonResourceURLs" not in rule and "*" not in rule["apiGroups"]
        for resource in rule["resources"]:
            assert "/" not in resource and "*" not in resource and resource != "secrets"
    name = revision(pod)
    env = job["spec"]["template"]["spec"]["containers"][0]["env"]
    assert name and name.startswith("hermes-revision-")
    assert env == [{"name": "HERMES_REVISION", "value": name}]
    return name


with tempfile.TemporaryDirectory() as directory:
    app = shutil.copytree(Path(__file__).resolve().parents[1], Path(directory) / "app")
    baseline = render(app, smoke=True)
    for path in [app / "sandbox.yaml", *sorted((app / "config").iterdir()), *sorted((app / "tools").iterdir())]:
        original = path.read_bytes()
        path.write_bytes(original + b"\n")
        assert render(app) != baseline, path
        path.write_bytes(original)
    policy = app / "network-policy.yaml"
    policy.write_bytes(policy.read_bytes() + b"\n")
    assert render(app) == baseline
