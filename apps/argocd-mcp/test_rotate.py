import base64
import json
import time
import unittest
from unittest.mock import patch

import rotate as r


class Rotation(unittest.TestCase):
    def setUp(self):
        self.secret = {"metadata": {"resourceVersion": "1"}, "data": {"registry.json": "W10="}}
        self.deployment = {
            "metadata": {"generation": 1, "resourceVersion": "1"},
            "spec": {"replicas": 1, "template": {"metadata": {}}},
            "status": {"observedGeneration": 1, "replicas": 1, "updatedReplicas": 1, "availableReplicas": 1},
        }
        self.tokens = {"unrelated": {"id": "unrelated", "issuedAt": 1}}
        self.writes = []
        self.reject = False
        self.conflict = False
        self.enterContext(patch.object(r, "request", self.api))
        self.enterContext(patch.object(r.time, "sleep"))

    def api(self, path, method="GET", body=None, token=None):
        if method in {"PATCH", "DELETE"}:
            self.writes.append(path)
        if path == r.LOGIN:
            return {"data": {"password": base64.b64encode(b"fixture")}}
        if path == "/api/v1/session":
            self.assertEqual(body["username"], r.ACCOUNT)
            return {"token": "session"}
        if path == r.SELF:
            if token != "session" and (self.reject or token not in self.tokens):
                raise RuntimeError("rejected")
            return {"name": r.ACCOUNT, "enabled": True, "tokens": list(self.tokens.values())}
        if path == r.SELF + "/token":
            self.assertEqual(body["expiresIn"], 90 * r.DAY)
            key = body["id"]
            self.tokens[key] = {"id": key, "issuedAt": time.time(), "expiresAt": time.time() + body["expiresIn"]}
            return {"token": key}
        if method == "DELETE":
            self.tokens.pop(path.split("/")[-1])
            return {}
        if path == r.SECRET:
            if body:
                if self.conflict:
                    raise RuntimeError("conflict")
                self.assertEqual(body["metadata"]["resourceVersion"], "1")
                self.secret.update(body)
            return self.secret
        if path == r.DEPLOYMENT:
            if body:
                self.deployment["spec"].update(body["spec"])
            return self.deployment
        self.fail(path)

    def due(self):
        r.rotate()
        old = self.secret["metadata"]["annotations"][r.MARK]
        self.tokens[old].update(issuedAt=1, expiresAt=time.time() + 29 * r.DAY)
        self.writes.clear()
        return old

    def test_bootstrap_then_noop(self):
        r.rotate()
        self.assertEqual(self.writes, [r.SECRET, r.DEPLOYMENT])
        registry = json.loads(base64.b64decode(self.secret["data"]["registry.json"]))
        self.assertEqual(registry[0]["baseUrl"], r.BASE)
        self.writes.clear()
        r.rotate()
        self.assertFalse(self.writes)

    def test_revoke_only_after_rollout(self):
        old = self.due()
        self.deployment["status"]["availableReplicas"] = 0
        with self.assertRaises(RuntimeError):
            r.rotate()
        self.assertIn(old, self.tokens)
        self.deployment["status"]["availableReplicas"] = 1
        r.rotate()
        self.assertEqual(self.writes, [r.SECRET, r.DEPLOYMENT, r.SELF + "/token/" + old])
        self.assertIn("unrelated", self.tokens)

    def test_invalid_token_preserves_registry(self):
        old = self.due()
        self.reject = True
        with self.assertRaises(RuntimeError):
            r.rotate()
        self.assertFalse(self.writes)
        self.assertIn(old, self.tokens)

    def test_conflict_prevents_restart(self):
        old = self.due()
        self.conflict = True
        with self.assertRaises(RuntimeError):
            r.rotate()
        self.assertEqual(self.writes, [r.SECRET])
        self.assertIn(old, self.tokens)

    def test_unmanaged_registry_is_not_replaced(self):
        self.secret["data"]["registry.json"] = base64.b64encode(b"[{}]")
        with self.assertRaises(RuntimeError):
            r.rotate()
        self.assertFalse(self.writes)
