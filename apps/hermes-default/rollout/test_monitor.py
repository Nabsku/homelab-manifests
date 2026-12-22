import contextlib
import io
import json
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch
from urllib.parse import parse_qs, urlsplit


SCRIPT = Path(__file__).resolve().parents[1] / "tools" / "monitor"


class Monitor(unittest.TestCase):
    def call(self, *args, data=b'[]', status=200):
        cli = runpy.run_path(str(SCRIPT))
        out = io.StringIO()
        with patch.dict(cli["main"].__globals__, trust=lambda: object()), \
                patch("http.client.HTTPSConnection") as conn, \
                patch.object(Path, "read_text", return_value="fixture"), contextlib.redirect_stdout(out):
            response = conn.return_value.getresponse.return_value
            response.status = status
            response.read.return_value = data
            cli["main"](list(args))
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
        for args, path in [(["labels"], "labels"), (["values", "job"], "label/job/values"),
                           (["metrics"], "label/__name__/values")]:
            self.assertIn("test", self.call(*args, data=data))
            self.assertEqual(urlsplit(self.request[1]).path, "/prometheus/api/v1/" + path)

    def test_bad_args(self):
        for args in [["prom", "up", "--since", "365d"], ["values", "../status"],
                     ["prom", "up", "--step", "5s"], ["prom", "up", "--since", "1d", "--step", "1s"]]:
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
            with self.assertRaises(SystemExit) as exc:
                self.call("alerts", status=status, data=data)
            self.assertNotIn("never print", str(exc.exception))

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
