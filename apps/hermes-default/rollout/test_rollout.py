import unittest
from unittest.mock import Mock, patch

from rollout import Kubernetes, SANDBOX, rollout

REV = "hermes-revision-0123456789"


def spec(revision: str) -> dict:
    env = [{"name": "HERMES_REVISION", "value": revision}]
    return {"containers": [{"name": "gateway", "env": env}]}


def pod(uid: str, revision: str, ready: bool = True) -> dict:
    owner = {"kind": "Sandbox", "name": "hermes-default", "uid": "owner", "controller": True}
    return {
        "metadata": {"uid": uid, "ownerReferences": [owner]},
        "spec": spec(revision),
        "status": {"conditions": [{"type": "Ready", "status": str(ready)}]},
    }


class RolloutTest(unittest.TestCase):
    def setUp(self) -> None:
        self.sandbox = {
            "metadata": {"uid": "owner", "generation": 3},
            "spec": {"operatingMode": "Running", "podTemplate": {"spec": spec(REV)}},
        }
        self.api = Mock()
        self.api.get.side_effect = lambda path: self.sandbox if path == SANDBOX else self.pods.pop(0)

    def test_current_pod_is_not_evicted(self) -> None:
        self.pods = [pod("current", REV)]
        rollout(self.api, REV)
        self.api.evict.assert_not_called()

    def test_wait_for_new_ready_uid(self) -> None:
        old = pod("old", "previous")
        self.pods = [old, old, None, pod("new", REV, False), pod("new", REV)]
        rollout(self.api, REV, interval=0)
        self.api.evict.assert_called_once_with("old")
        self.assertFalse(self.pods)

    def test_foreign_pod_is_never_evicted(self) -> None:
        other = pod("old", "previous")
        other["metadata"]["ownerReferences"][0]["uid"] = "foreign"
        self.pods = [other]
        with self.assertRaises(RuntimeError):
            rollout(self.api, REV, interval=0)
        self.api.evict.assert_not_called()

    def test_stale_hook_and_suspended_sandbox_fail_closed(self) -> None:
        self.pods = [pod("old", "previous")]
        with self.assertRaises(RuntimeError):
            rollout(self.api, "hermes-revision-abcdefghij")
        self.sandbox["spec"]["operatingMode"] = "Suspended"
        with self.assertRaises(RuntimeError):
            rollout(self.api, REV)
        self.api.evict.assert_not_called()

    def test_no_second_eviction_on_bad_replacement(self) -> None:
        self.pods = [pod("old", "previous"), pod("new", "previous")]
        with self.assertRaises(RuntimeError):
            rollout(self.api, REV, interval=0)
        self.api.evict.assert_called_once_with("old")

    def test_timeout_and_unhashed_revision(self) -> None:
        with self.assertRaises(ValueError):
            rollout(self.api, "hermes-revision")
        with self.assertRaises(TimeoutError):
            rollout(self.api, REV, timeout=0)
        self.api.evict.assert_not_called()

    def test_eviction_uses_uid_and_default_grace(self) -> None:
        with patch.object(Kubernetes, "request") as request:
            Kubernetes.__new__(Kubernetes).evict("old")
        path, body = request.call_args.args
        self.assertEqual(path, "/api/v1/namespaces/hermes-default/pods/hermes-default/eviction")
        self.assertEqual(body["deleteOptions"], {"preconditions": {"uid": "old"}})
