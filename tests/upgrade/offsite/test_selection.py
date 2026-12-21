"""Offline selection with real Git trees, independent of repository history."""

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from promotion import Promotion, current, select
from selection import Revisions, applications, git, selections

APP = Path("apps/demo")
IMAGE = "registry.example/demo:v1@sha256:" + "a" * 64
NEXT = "registry.example/demo:v2@sha256:" + "b" * 64


def deployment(image: str) -> str:
    return f"kind: Deployment\nspec:\n  template:\n    spec:\n      containers:\n        - name: demo\n          image: {image}\n"


def commit(file: Path, content: str, *parents: str) -> str:
    file.write_text(content)
    git("add", str(file))
    tree = git("write-tree").decode().strip()
    args = [arg for parent in parents for arg in ("-p", parent)]
    return git("commit-tree", tree, "-m", "fixture", *args).decode().strip()


class Selection(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, Path.cwd())
        os.chdir(tmp.name)
        self.enterContext(patch.dict(os.environ, PATH=os.environ["PATH"], HOME=tmp.name, clear=True))
        git("init", "-q")
        git("config", "user.name", "Replay")
        git("config", "user.email", "replay@example.invalid")
        for path in (APP, Path("platform/cert-manager")):
            path.mkdir(parents=True)
            (path / "app.yaml").write_text(f"name: {path.name}\nreplay: offsite\n")

    def test_source_uses_trusted_enrollment(self) -> None:
        descriptor = APP / "app.yaml"
        trusted = descriptor.read_text()
        base = commit(descriptor, trusted)
        local = commit(descriptor, trusted.replace("offsite", "local"), base)
        renamed = commit(descriptor, trusted.replace("demo", "other"), base)
        descriptor.write_text(trusted)
        (selected,) = selections(Revisions(base, local), rendered=False)
        self.assertEqual(selected.app, {"name": "demo", "path": "apps/demo", "namespace": "demo", "replay": "offsite"})
        self.assertEqual(selected.raw, git("show", f"{local}:{descriptor}"))
        self.assertEqual(selected.values["replay"], "local")
        with self.assertRaisesRegex(ValueError, "descriptor"):
            applications(Revisions(base, renamed), rendered=False)

    def event(self, before: str, after: str, path: Path = APP) -> None:
        manifest = path / "manifest.yaml"
        base = commit(manifest, before)
        head = commit(manifest, after, base)
        merge = commit(manifest, after, base, head)
        os.environ.update(BASE=base, CANDIDATE=head, GITHUB_SHA=merge, GITHUB_HEAD_REF=f"environments/prod-next/{path}")

    def test_image_only(self) -> None:
        self.event(deployment(IMAGE), deployment(NEXT))
        self.assertEqual(select(), Promotion("apps/demo", {"BASE_IMAGE": IMAGE, "CANDIDATE_IMAGE": NEXT}))
        for invalid in (NEXT.split("@")[0], NEXT.replace("/demo", "/other"), NEXT[:-1]):
            self.event(deployment(IMAGE), deployment(invalid))
            self.assertIsNone(select())

    def test_mixed_changes(self) -> None:
        self.event(deployment(IMAGE), deployment(NEXT))
        os.environ["GITHUB_SHA"] = commit(Path("unrelated"), "extra", os.environ["BASE"], os.environ["CANDIDATE"])
        self.assertIsNone(select())

    def test_merge_contract(self) -> None:
        self.event(deployment(IMAGE), deployment(NEXT))
        base, head = os.environ["BASE"], os.environ["CANDIDATE"]
        os.environ["GITHUB_SHA"] = commit(APP / "manifest.yaml", deployment(NEXT) + "# mismatch\n", base, head)
        with self.assertRaises(subprocess.CalledProcessError) as error:
            select()
        self.assertEqual(error.exception.returncode, 1)
        os.environ["BASE"] = head
        with self.assertRaisesRegex(SystemExit, "Merge parents"):
            select()

    def test_stale_promotion(self) -> None:
        self.event(deployment(IMAGE), deployment(NEXT))
        os.environ.update(GITHUB_REPOSITORY="owner/repo", PROMOTION="7")
        base = {"ref": "environments/prod", "sha": os.environ["BASE"]}
        head = {
            "ref": os.environ["GITHUB_HEAD_REF"],
            "sha": os.environ["CANDIDATE"],
            "repo": {"full_name": "owner/repo"},
        }
        pr = {"state": "open", "draft": False, "base": base, "head": head}
        with patch("promotion.subprocess.check_output", return_value=json.dumps(pr)) as gh:
            current()
            for change in (
                {"base": base | {"sha": "moved"}},
                {"head": head | {"sha": "moved"}},
                {"head": head | {"repo": {"full_name": "fork/repo"}}},
                {"draft": True},
                {"state": "closed"},
            ):
                gh.return_value = json.dumps(pr | change)
                with self.subTest(change=change), self.assertRaisesRegex(SystemExit, "current promotion"):
                    current()

    def test_cert_manager_replay_tracks_only_service_monitor_crd(self) -> None:
        path = Path("platform/cert-manager")
        commit(path / "manifest.yaml", deployment(IMAGE))
        stack = Path("platform/kube-prometheus-stack/manifest.yaml")
        stack.parent.mkdir()
        crd = "kind: CustomResourceDefinition\nmetadata:\n  name: servicemonitors.monitoring.coreos.com\n"
        base = commit(stack, crd)
        unrelated = commit(stack, crd + "---\n" + deployment(NEXT), base)
        changed = commit(stack, crd + "spec: {scope: Namespaced}\n", unrelated)
        command = [sys.executable, "-B", Path(__file__).parents[1] / "baseline.py", base]
        subprocess.run([*command, unrelated, path], check=True)
        result = subprocess.run([*command, changed, path], check=False, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("ServiceMonitor CRD changed", result.stderr)

    def test_cert_manager(self) -> None:
        path = Path("platform/cert-manager")
        roles = ["controller", "cainjector", "webhook", "startupapicheck"]
        pin = "v1.0.0@sha256:" + "a" * 64
        old = "".join(f"  image: quay.io/jetstack/cert-manager-{role}:{pin}\n" for role in roles)
        old += f"  - --acme-http01-solver-image=quay.io/jetstack/cert-manager-acmesolver:{pin}\n"
        new = old.replace("v1.0.0", "v1.1.0")
        self.event(old, new, path)
        self.assertEqual(select(), Promotion(str(path), {}))
        for rejected in (new.replace("v1.1.0", "v1.0.0", 1), new + "# extra\n"):
            self.event(old, rejected, path)
            self.assertIsNone(select())


class Capacity(unittest.TestCase):
    def test_choice(self) -> None:
        from run import cheapest_available

        def offer(name: str, rate: str, available: bool = True) -> dict:
            return {
                "name": name,
                "deprecated": False,
                "locations": [{"name": "fsn1", "available": available}],
                "prices": [{"location": "fsn1", "price_hourly": {"net": rate}}],
            }

        def choose(*offers: dict) -> str:
            return cheapest_available(offers, "cx43", "cpx42")

        self.assertEqual(choose(offer("cx43", "10"), offer("cpx42", "2")), "cpx42")
        self.assertEqual(choose(offer("cpx42", "2"), offer("cx43", "2")), "cx43")
        with self.assertRaisesRegex(RuntimeError, "fsn1"):
            choose(offer("cx53", "1"), offer("cx43", "1", False))
