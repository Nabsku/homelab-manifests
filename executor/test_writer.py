import io
import json
import os
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "apps/executor/integrations"))
import writer


PATH = "/api/v1/namespaces/executor/secrets/executor-bootstrap-output"
SA = Path("/var/run/secrets/kubernetes.io/serviceaccount")
DATA = {"EXECUTOR_ORGANIZATION": "b3Jn", "EXECUTOR_ACCESS_TOKEN": "c2FtcGxl"}


def response(body, status=200):
    result = io.BytesIO(json.dumps(body).encode())
    result.status = status
    return result


class WriterTests(unittest.TestCase):
    def setUp(self):
        self.addCleanup(patch.stopall)
        patch.dict(os.environ, KUBERNETES_SERVICE_HOST="10.0.0.1",
                   KUBERNETES_SERVICE_PORT_HTTPS="6443").start()
        self.read = patch.object(Path, "read_text", autospec=True, return_value="projected\n").start()
        self.tls = patch("writer.ssl.create_default_context").start()
        self.connection = patch("writer.http.client.HTTPSConnection").start()
        self.conn = self.connection.return_value

    def test_create_once(self):
        self.conn.getresponse.side_effect = [response({"metadata": {"resourceVersion": "42"}}),
                                             response({"data": DATA})]
        save = writer.preflight()
        self.conn.request.assert_called_once_with("GET", PATH, None, {"Authorization": "Bearer projected"})
        save("org", "sample")
        self.read.assert_called_with(SA / "token")
        self.tls.assert_called_with(cafile=SA / "ca.crt")
        self.connection.assert_called_with("10.0.0.1", 6443, context=self.tls.return_value, timeout=20)
        method, path, body, headers = self.conn.request.call_args.args
        self.assertEqual((method, path), ("PATCH", PATH))
        self.assertEqual(headers, {"Authorization": "Bearer projected",
                                   "Content-Type": "application/json-patch+json"})
        self.assertEqual(json.loads(body), [
            {"op": "test", "path": "/metadata/resourceVersion", "value": "42"},
            {"op": "add", "path": "/data", "value": DATA},
        ])
        with self.assertRaises(RuntimeError):
            save("org", "second")
        self.assertEqual(self.conn.request.call_count, 2)
    def test_require_empty_writable_versioned_secret(self):
        metadata = {"resourceVersion": "42"}
        for secret in [
            {}, {"metadata": {"resourceVersion": ""}}, {"metadata": {"resourceVersion": 42}},
            {"metadata": metadata, "data": DATA},
            {"metadata": metadata, "data": {"EXECUTOR_ACCESS_TOKEN": ""}},
            {"metadata": metadata, "data": {"EXECUTOR_ORGANIZATION": "b3Jn"}},
            {"metadata": metadata, "data": {"other": ""}},
            {"metadata": metadata, "immutable": True},
            {"metadata": dict(metadata, deletionTimestamp="2026-01-01T00:00:00Z")},
        ]:
            with self.subTest(secret=secret), self.assertRaises(RuntimeError):
                self.conn.getresponse.return_value = response(secret)
                writer.preflight()
        self.assertTrue(all(call.args[0] == "GET" for call in self.conn.request.call_args_list))

    def test_no_create_redirect_or_error_body_disclosure(self):
        for status in (307, 403, 404):
            self.conn.getresponse.return_value = response("sensitive", status)
            with self.assertRaisesRegex(RuntimeError, f"^Kubernetes HTTP {status}$"):
                writer.preflight()
            self.conn.request.assert_called_once()
            self.assertEqual(self.conn.request.call_args.args[0], "GET")
            self.conn.reset_mock()

    def test_no_retry_after_race_or_unconfirmed_patch(self):
        for result in [response("sensitive", 409), response("sensitive", 422),
                       response({"data": {"EXECUTOR_ORGANIZATION": "b3Jn"}}),
                       response({"data": dict(DATA, EXECUTOR_ACCESS_TOKEN="different")})]:
            self.conn.getresponse.side_effect = [
                response({"metadata": {"resourceVersion": "42"}, "data": {}}), result]
            save = writer.preflight()
            with self.assertRaises(RuntimeError) as failure:
                save("org", "sample")
            self.assertNotIn("sensitive", str(failure.exception))
            with self.assertRaises(RuntimeError):
                save("org", "second")
            self.assertEqual(self.conn.request.call_count, 2)
            self.conn.reset_mock()
