import io
import json
import unittest
from unittest.mock import patch

import media


class ScaleRequest(unittest.TestCase):
    def test_apply_explicit_zero_to_scale(self):
        with (
            patch.object(media.Path, "read_text", return_value="test"),
            patch.object(media.ssl, "create_default_context"),
            patch.object(media, "urlopen", return_value=io.BytesIO(b"{}")) as send,
        ):
            media.scale("radarr", {"metadata": {"resourceVersion": "23"}}, 0)
        req = send.call_args.args[0]
        self.assertEqual(req.get_method(), "PATCH")
        self.assertEqual(req.get_header("Content-type"), "application/apply-patch+yaml")
        self.assertTrue(req.full_url.endswith("/deployments/radarr/scale?fieldManager=tuppr-media-stop&force=true"))
        self.assertEqual(
            json.loads(req.data),
            {
                "apiVersion": "autoscaling/v1",
                "kind": "Scale",
                "metadata": {"name": "radarr", "namespace": "sabnzbd", "resourceVersion": "23"},
                "spec": {"replicas": 0},
            },
        )


class Maintenance(unittest.TestCase):
    def setUp(self):
        self.resources = {
            media.POLICY: {"value": "allow-if-replica-is-stopped"},
            media.CLAIM: {"spec": {"volumeName": "pv"}},
            media.VOLUMES + "pv": {"status": {"state": "detached"}},
        }
        for name in media.APPS:
            self.resources[media.DEPLOYMENTS + name] = {
                "metadata": {"resourceVersion": "23", "managedFields": []},
                "spec": {"replicas": 1},
            }
        self.calls = []
        self.enterContext(patch.object(media, "request", side_effect=self.api))

    def api(self, path, body=None):
        if body is None:
            return self.resources[path]
        deployment, manager = path.split("/scale?fieldManager=")
        manager = manager.removesuffix("&force=true")
        obj = self.resources[deployment]
        self.assertEqual(body["metadata"]["resourceVersion"], obj["metadata"]["resourceVersion"])
        obj["spec"]["replicas"] = body["spec"]["replicas"]
        obj["metadata"]["managedFields"] = [{"manager": manager, "fieldsV1": {"f:spec": {"f:replicas": {}}}}]
        self.calls.append((deployment, manager))

    def test_wait_for_detach_and_restore_only_owned_scales(self):
        offline = media.DEPLOYMENTS + "bazarr"
        self.resources[offline]["spec"]["replicas"] = 0
        volume = self.resources[media.VOLUMES + "pv"]["status"]
        volume["state"] = "detaching"
        with patch.object(media.time, "sleep", side_effect=lambda _: volume.update(state="detached")) as sleep:
            media.stop()
            sleep.assert_called_once()
        expected = {media.DEPLOYMENTS + app for app in media.APPS} - {offline}
        self.assertEqual(set(self.calls), {(path, "tuppr-media-stop") for path in expected})
        self.assertTrue(all(self.resources[path]["spec"]["replicas"] == 0 for path in expected))
        self.calls.clear()
        media.restore()
        media.restore()
        self.assertCountEqual(self.calls, [(path, "tuppr-media-restore") for path in expected])
        self.assertTrue(all(self.resources[path]["spec"]["replicas"] == 1 for path in expected))
        self.assertEqual(self.resources[offline]["spec"]["replicas"], 0)

    def test_preflight_before_writes(self):
        self.resources[media.POLICY]["value"] = "always-allow"
        with self.assertRaisesRegex(RuntimeError, "node-drain-policy"):
            media.stop()
        self.resources[media.POLICY]["value"] = "allow-if-replica-is-stopped"
        self.resources[media.DEPLOYMENTS + media.APPS[-1]]["spec"]["replicas"] = 2
        with self.assertRaisesRegex(RuntimeError, "replicas"):
            media.stop()
        self.assertFalse(self.calls)

    def test_post_hook_after_partial_stop(self):
        failed = media.DEPLOYMENTS + media.APPS[1]

        def fail_second(path, body=None):
            if path.startswith(failed + "/scale"):
                raise OSError("conflict")
            return self.api(path, body)

        with patch.object(media, "request", side_effect=fail_second), self.assertRaises(OSError):
            media.stop()
        media.restore()
        first = media.DEPLOYMENTS + media.APPS[0]
        self.assertEqual(self.calls, [(first, "tuppr-media-stop"), (first, "tuppr-media-restore")])

    def test_restore_continues_after_api_failure(self):
        media.stop()
        self.calls.clear()
        del self.resources[media.DEPLOYMENTS + media.APPS[0]]
        with self.assertRaises(ExceptionGroup):
            media.restore()
        self.assertEqual(len(self.calls), len(media.APPS) - 1)

    def test_recover_only_after_current_upgrade_finishes(self):
        upgrade = {"metadata": {"generation": 2}, "status": {"observedGeneration": 1, "phase": "Failed"}}
        self.resources[media.UPGRADE] = upgrade
        media.stop()
        self.calls.clear()
        media.recover()
        upgrade["status"].update(observedGeneration=2, phase="Upgrading")
        media.recover()
        self.assertFalse(self.calls)
        upgrade["status"]["phase"] = "Failed"
        media.recover()
        media.recover()
        self.assertEqual(len(self.calls), len(media.APPS))
