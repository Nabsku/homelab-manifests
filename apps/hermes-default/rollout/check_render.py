"""Exercise the revision transformer with the repository's pinned Kustomize."""

import json
import shutil
import subprocess
import tempfile
from pathlib import Path

from rollout import revision


def render(root: Path) -> str:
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
    (binding,) = [obj for obj in objects if obj["kind"] == "ClusterRoleBinding"]
    assert binding["subjects"] == [{"kind": "ServiceAccount", "name": observer, "namespace": "hermes-default"}]
    (role,) = [obj for obj in objects if obj["kind"] == "ClusterRole"]
    assert binding["roleRef"]["name"] == role["metadata"]["name"] == observer
    inventory = set()
    for rule in role["rules"]:
        assert set(rule["verbs"]) == {"get", "list", "watch"}
        assert "nonResourceURLs" not in rule and "*" not in rule["apiGroups"]
        for resource in rule["resources"]:
            assert "/" not in resource and "*" not in resource
            assert resource not in {"secrets", "configmaps"}
            inventory.update((group, resource) for group in rule["apiGroups"])
    assert {("", "nodes"), ("", "pods"), ("apps", "deployments"), ("resource.k8s.io", "resourceslices")} <= inventory
    name = revision(pod)
    env = job["spec"]["template"]["spec"]["containers"][0]["env"]
    assert name and name.startswith("hermes-revision-")
    assert env == [{"name": "HERMES_REVISION", "value": name}]
    return name


with tempfile.TemporaryDirectory() as directory:
    app = shutil.copytree(Path(__file__).resolve().parents[1], Path(directory) / "app")
    baseline = render(app)
    for path in [app / "sandbox.yaml", *sorted((app / "config").iterdir()), *sorted((app / "tools").iterdir())]:
        original = path.read_bytes()
        path.write_bytes(original + b"\n")
        assert render(app) != baseline, path
        path.write_bytes(original)
    policy = app / "network-policy.yaml"
    policy.write_bytes(policy.read_bytes() + b"\n")
    assert render(app) == baseline
