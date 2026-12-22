import contextlib
import io
import json
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch
from urllib.parse import parse_qs, urlsplit


SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "monitor.py"


class Monitor(unittest.TestCase):
    def call(self, *args, data=b"[]", status=200):
        cli = runpy.run_path(str(SCRIPT))
        out = io.StringIO()
        with (
            patch.dict(cli["main"].__globals__, trust=lambda: object()),
            patch("http.client.HTTPSConnection") as conn,
            patch.object(Path, "read_text", return_value="fixture"),
            contextlib.redirect_stdout(out),
        ):
            response = conn.return_value.getresponse.return_value
            response.status = status
            response.read.return_value = data
            self.code = cli["main"](list(args))
            self.request = conn.return_value.request.call_args.args
        return out.getvalue()

    def test_alerts(self):
        self.assertTrue(SCRIPT.is_file(), "monitor missing")
        rows = self.call("alerts", "--severity", "critical", "--json", data=b'[{"labels":{"alertname":"Queue"}}]')
        self.assertEqual(json.loads(rows)[0]["labels"]["alertname"], "Queue")
        self.assertEqual(self.request[0], "GET")
        self.assertEqual(urlsplit(self.request[1]).path, "/alertmanager/api/v2/alerts")
        self.assertEqual(parse_qs(urlsplit(self.request[1]).query)["filter"], ["severity=critical"])

    def test_prom(self):
        data = b'{"status":"success","data":{"resultType":"matrix","result":[]}}'
        self.assertEqual(self.call("prom", "up", "--since", "1h", "--step", "30s", "--json", data=data).strip(), "[]")
        self.assertEqual(self.request[:2], ("POST", "/prometheus/api/v1/query_range"))
        params = parse_qs(self.request[2])
        self.assertEqual(int(params["end"][0]) - int(params["start"][0]), 3600)
        self.assertEqual(params["step"], ["30"])
        self.call("prom", "up", data=data)
        self.assertEqual(self.request[1], "/prometheus/api/v1/query")

    def test_discovery(self):
        data = b'{"status":"success","data":["test"]}'
        for args, path in [
            (["labels"], "labels"),
            (["values", "job"], "label/job/values"),
            (["metrics"], "label/__name__/values"),
        ]:
            self.assertIn("test", self.call(*args, data=data))
            self.assertEqual(urlsplit(self.request[1]).path, "/prometheus/api/v1/" + path)

    def test_bad_args(self):
        for args in [
            ["prom", "up", "--since", "365d"],
            ["values", "../status"],
            ["prom", "up", "--step", "5s"],
            ["prom", "up", "--since", "1d", "--step", "1s"],
        ]:
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                self.call(*args)

    def test_namespace_and_redaction(self):
        data = b'{"_msg":"Bearer example.test password=hidden","token":"private"}\n{"_msg":"ok"}'
        result = self.call("logs", "error | fields _msg", "--namespace", "argocd", "--json", data=data)
        self.assertEqual(len(json.loads(result)), 2)
        self.assertNotRegex(result, "example.test|hidden|private")
        self.assertEqual(parse_qs(self.request[2])["extra_filters"], ['namespace:="argocd"'])

    def test_text(self):
        text = self.call("alerts", data=b'[{"labels":{"alertname":"Queue","severity":"critical"}}]')
        self.assertIn("critical", text)
        self.assertNotIn("labels", text)
        self.assertIn("No results", self.call("silences"))

    def test_bounds(self):
        for status, data in [(200, b" " * 1048577), (302, b"never print this"), (401, b"denied")]:
            with contextlib.redirect_stderr(io.StringIO()) as err:
                self.assertEqual(self.call("alerts", status=status, data=data), "")
            self.assertEqual(self.code, 3)
            self.assertNotIn("never print", err.getvalue())

    def test_health(self):
        cli = runpy.run_path(str(SCRIPT))

        def fixture(ctx, path, **params):
            if path.startswith("/prometheus/"):
                return {"status": "success", "data": {"result": [{"metric": {"state": "1"}, "value": [0, "9"]}]}}
            if path.startswith("/victorialogs/"):
                return [{"count(*)": "42"}]
            return [{"labels": {"severity": "critical"}, "status": {"state": "active"}}]

        with patch.dict(cli["main"].__globals__, trust=lambda: object(), fetch=fixture):
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                cli["main"](["health", "--json"])
            result = json.loads(out.getvalue())
            self.assertEqual(result["targets"], {"up": 9, "down": 0})
            self.assertEqual(result["logs_5m"], 42)
            self.assertEqual(result["active_alerts"], {"critical": 1})

    def test_partial(self):
        cli = runpy.run_path(str(SCRIPT))

        def fixture(ctx, path, **params):
            if path.startswith("/victorialogs/"):
                raise TimeoutError("private detail")
            if path.startswith("/prometheus/"):
                return {"status": "success", "data": {"result": [{"metric": {"state": "0"}, "value": [0, "2"]}]}}
            return [{"labels": {"severity": "critical"}, "status": {"state": "active"}}]

        with patch.dict(cli["main"].__globals__, trust=lambda: object(), fetch=fixture):
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                code = cli["main"](["health", "--json", "--check"])
            result = json.loads(out.getvalue())
            self.assertEqual(code, 3)
            self.assertEqual(result["targets"]["down"], 2)
            self.assertIsNone(result["logs_5m"])
            self.assertEqual(result["active_alerts"], {"critical": 1})
            self.assertIn("timeout", result["errors"]["victorialogs"])
            self.assertNotIn("private detail", out.getvalue())

    def test_limit_warning(self):
        data = json.dumps(
            {"status": "success", "warnings": ["results truncated due to limit"], "data": ["up"]}
        ).encode()
        with contextlib.redirect_stderr(io.StringIO()) as err:
            self.assertIn("up", self.call("metrics", data=data))
        self.assertIn("limit", err.getvalue())

    def test_check_status(self):
        status = runpy.run_path(str(SCRIPT))["status"]
        for alerts, down, logs, expected in [
            ({"none": 1}, 0, 3, 0),
            ({"warning": 2}, 0, 1, 1),
            ({}, 0, 0, 1),
            ({"critical": 1}, 0, 0, 2),
            ({}, 2, 1, 2),
        ]:
            snapshot = {"active_alerts": alerts, "targets": {"up": 5, "down": down}, "logs_5m": logs, "errors": {}}
            self.assertEqual(status(snapshot, True), expected)
            self.assertEqual(status(snapshot, False), 0)

    def test_sensitive_fields(self):
        data = json.dumps(
            {
                "token_count": 8,
                "_msg": "token_count: 8",
                "access_token": "hidden",
                "nested": [
                    "password hidden",
                    "https://user:***@example.org",
                    "Authorization: Basic ***",
                    "api-key=hidden",
                    {"clientSecret": "hidden"},
                    "Bearer hidden",
                    "-----BEGIN PRIVATE KEY-----" + chr(10) + "hidden",
                ],
            }
        ).encode()
        out = self.call("logs", "*", "--json", data=data)
        self.assertNotIn("hidden", out)
        self.assertEqual(json.loads(out)[0]["token_count"], 8)
        self.assertIn("token_count: 8", out)

    def test_invalid_data(self):
        for args, raw in [
            (("alerts",), b"[null]"),
            (("logs", "*"), b"{bad"),
            (
                ("prom", "up"),
                b'{"status":"success","data":{"resultType":"vector","result":[{"metric":{},"value":[]}]}}',
            ),
        ]:
            with contextlib.redirect_stderr(io.StringIO()) as err:
                self.assertEqual(self.call(*args, "--json", data=raw), "")
            self.assertEqual(self.code, 3)
            self.assertIn("malformed", err.getvalue())

    def test_http_failure(self):
        for status, reason in [
            (401, "authentication"),
            (403, "authorization"),
            (429, "rate limited"),
            (503, "backend unavailable"),
        ]:
            with contextlib.redirect_stderr(io.StringIO()) as err:
                self.call("alerts", status=status, data=b"private")
            self.assertEqual(self.code, 3)
            self.assertIn(reason, err.getvalue())
            self.assertNotIn("private", err.getvalue())

    def test_retry_reloads_identity(self):
        import time
        from unittest.mock import Mock

        main = runpy.run_path(str(SCRIPT))["main"]
        with (
            patch.dict(main.__globals__, trust=Mock(return_value=object())),
            patch("http.client.HTTPSConnection") as conn,
            patch.object(Path, "read_text", side_effect=["first", "second"]),
            patch("time.sleep"),
        ):
            client = conn.return_value
            client.getresponse.side_effect = [
                Mock(status=503),
                Mock(status=200, length=0, read=Mock(return_value=b"[]")),
            ]
            self.assertEqual(main.__globals__["fetch"](time.monotonic() + 5, "/alerts"), [])
            self.assertEqual(
                [x.kwargs["headers"]["Authorization"] for x in client.request.call_args_list],
                ["Bearer first", "Bearer second"],
            )
            self.assertEqual(main.__globals__["trust"].call_count, 2)

    def test_tls_and_deadline(self):
        import ssl, time
        from unittest.mock import Mock

        cli = runpy.run_path(str(SCRIPT))
        for exc, reason in [
            (ssl.SSLError("hidden"), "TLS"),
            (TimeoutError("hidden"), "timeout"),
            (ConnectionResetError("hidden"), "unreachable"),
        ]:
            request = Mock(side_effect=exc)
            with patch.dict(cli["main"].__globals__, request=request), patch("time.sleep"):
                with self.assertRaisesRegex(cli["Failure"], reason):
                    cli["fetch"](time.monotonic() + 4, "/alerts")
                self.assertEqual(request.call_count, 2 if reason == "unreachable" else 1)
                with self.assertRaisesRegex(cli["Failure"], "deadline"):
                    cli["fetch"](0, "/alerts")
                self.assertEqual(request.call_count, 2 if reason == "unreachable" else 1)

    def test_bundle_replacement(self):
        import tempfile, subprocess

        cli = runpy.run_path(str(SCRIPT))
        with tempfile.TemporaryDirectory() as tmp:
            ca = Path(tmp) / "ca.crt"
            with patch.dict(cli["main"].__globals__, CA=ca):
                with self.assertRaises(cli["Failure"]):
                    cli["trust"]()
                for name in ["before", "after"]:
                    temp = ca.with_suffix(".next")
                    subprocess.run(
                        [
                            "openssl",
                            "req",
                            "-x509",
                            "-newkey",
                            "ec",
                            "-pkeyopt",
                            "ec_paramgen_curve:prime256v1",
                            "-nodes",
                            "-keyout",
                            "/dev/null",
                            "-out",
                            str(temp),
                            "-subj",
                            "/CN=" + name,
                            "-addext",
                            "basicConstraints=critical,CA:TRUE",
                        ],
                        check=True,
                        stderr=subprocess.DEVNULL,
                    )
                    temp.replace(ca)
                    self.assertEqual(cli["trust"]().get_ca_certs()[0]["subject"][0][0][1], name)
                ca.write_text("broken")
                with self.assertRaises(cli["Failure"]):
                    cli["trust"]()

    def test_slow_backend_cannot_consume_next_probe_budget(self):
        import signal
        import time

        cli = runpy.run_path(str(SCRIPT))
        timer = signal.setitimer

        def short_timer(which, delay):
            return timer(which, min(0.05, delay))

        def fetch(deadline, path, **params):
            if path.startswith("/prometheus/"):
                time.sleep(1)
                raise AssertionError("deadline did not interrupt request")
            return []

        out = io.StringIO()
        with (
            patch.dict(cli["main"].__globals__, fetch=fetch),
            patch("signal.setitimer", short_timer),
            contextlib.redirect_stdout(out),
        ):
            self.assertEqual(cli["main"](["health", "--json"]), 3)
        result = json.loads(out.getvalue())
        self.assertIn("timeout", result["errors"]["prometheus"])
        self.assertIn("malformed", result["errors"]["victorialogs"])
        self.assertEqual(result["active_alerts"], {})
        self.assertEqual(signal.getitimer(signal.ITIMER_REAL), (0, 0))
