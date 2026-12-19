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
    name = revision(sandbox["spec"]["podTemplate"]["spec"])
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
