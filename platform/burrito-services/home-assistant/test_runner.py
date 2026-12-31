import json
import subprocess
from pathlib import Path
from unittest import TestCase

OVERLAY = Path(__file__).parent


def render(path: Path) -> list[dict]:
    stream = subprocess.check_output(["kustomize", "build", str(path)])
    return json.loads(subprocess.check_output(["yq", "eval-all", "-o=json", "[.]", "-"], input=stream))


class BurritoLayer(TestCase):
    def test_default_application_does_not_enroll_haos(self) -> None:
        for obj in render(OVERLAY.parent):
            self.assertFalse(obj["metadata"]["name"].startswith("home-assistant"))

    def test_haos_runner_mounts_verified_image_without_sharing_credentials(self) -> None:
        resources = {resource["kind"]: resource for resource in render(OVERLAY)}
        spec = resources["TerraformLayer"]["spec"]
        self.assertIs(spec["remediationStrategy"]["autoApply"], False)
        self.assertIs(spec["remediationStrategy"]["applyWithoutPlanArtifact"], False)
        self.assertEqual(spec["path"], "infrastructure/terraform-home-assistant")

        runner = spec["overrideRunnerSpec"]
        self.assertEqual(runner["serviceAccountName"], "terraform-runner")
        self.assertEqual(runner["metadata"]["labels"]["homelab.wahner.dev/management-api"], "proxmox")
        self.assertEqual(runner["podSecurityContext"]["seccompProfile"]["type"], "RuntimeDefault")
        self.assertIs(runner["podSecurityContext"]["runAsNonRoot"], True)
        (init,) = runner["initContainers"]
        self.assertEqual(init["securityContext"]["runAsGroup"], runner["podSecurityContext"]["fsGroup"])
        self.assertNotIn("envFrom", init)
        self.assertEqual(
            init["env"], [{"name": "ACTION", "valueFrom": {"fieldRef": {"fieldPath": "metadata.labels['burrito/action']"}}}]
        )
        self.assertIn({"name": "haos-image", "mountPath": "/haos-image", "readOnly": True}, runner["volumeMounts"])
        self.assertIn({"name": "haos-image", "mountPath": "/haos-image"}, init["volumeMounts"])
        prep_config = resources["ConfigMap"]
        volumes = {volume["name"]: volume for volume in runner["volumes"]}
        self.assertEqual(volumes["haos-image-prep"]["configMap"]["name"], prep_config["metadata"]["name"])
        self.assertEqual(json.loads(prep_config["data"]["image.json"]), json.loads((OVERLAY / "image.json").read_text()))
        self.assertIn("prepare_image.py", prep_config["data"])

        secret = resources["ExternalSecret"]["spec"]
        self.assertIn({"secretRef": {"name": secret["target"]["name"]}}, runner["envFrom"])
        self.assertEqual(
            {entry["secretKey"] for entry in secret["data"]},
            {"AWS_ACCESS_KEY_ID", "AWS_SECRET_ACCESS_KEY", "TF_VAR_state_passphrase", "PROXMOX_VE_API_TOKEN"},
        )
