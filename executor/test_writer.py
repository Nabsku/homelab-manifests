import io
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "apps/executor/integrations"))
import writer


class WriterTests(unittest.TestCase):
    @patch("writer.post")
    def test_create_once(self, post):
        post.side_effect = [{"accessToken": "short"}, {"secrets": [
            {"secretKey": "EXECUTOR_ACCESS_TOKEN"}, {"secretKey": "EXECUTOR_ORGANIZATION"}]}]
        save = writer.login("project", "client", "test")
        save("org", "sample")
        path, data, bearer = post.call_args.args
        self.assertEqual((path, bearer), ("/api/v4/secrets/batch", "short"))
        self.assertEqual(data, dict(projectId="project", environment="prod",
                                    secretPath="/kubernetes/Executor", secrets=[
                                        dict(secretKey="EXECUTOR_ORGANIZATION", secretValue="org"),
                                        dict(secretKey="EXECUTOR_ACCESS_TOKEN", secretValue="sample")]))
        with self.assertRaises(RuntimeError):
            save("org", "second")
        self.assertEqual(post.call_count, 2)

    @patch("writer.post")
    def test_pending_or_partial_is_not_success(self, post):
        for result in [{"approval": {}}, {"secrets": [{"secretKey": "EXECUTOR_ORGANIZATION"}]}]:
            post.side_effect = [{"accessToken": "short"}, result]
            with self.assertRaises(RuntimeError):
                writer.login("project", "client", "test")("org", "sample")

    @patch("writer.http.client.HTTPSConnection")
    def test_no_redirect_or_error_body_disclosure(self, connection):
        for status in (307, 400, 409):
            response = io.BytesIO(b"sensitive")
            response.status = status
            connection.return_value.getresponse.return_value = response
            with self.assertRaisesRegex(RuntimeError, f"^Infisical HTTP {status}$"):
                writer.login("project", "client", "test")
            connection.assert_called_with("app.infisical.com", timeout=20)
            connection.return_value.request.assert_called_once()
            connection.reset_mock()
