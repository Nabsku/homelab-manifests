#!/opt/hermes/.venv/bin/python -IB
"""Read from the homelab monitoring gateway, without logging credentials."""

import argparse
import http.client
import json
import random
import re
import signal
import ssl
import sys
import time
import urllib.parse
from collections import Counter
from pathlib import Path
from types import FrameType
from typing import Never, TypedDict

MAX_BYTES = 1 << 20
AM = {"alerts": "alerts", "groups": "alerts/groups", "silences": "silences", "receivers": "receivers"}


CA = Path("/var/run/monitoring-trust/ca.crt")
TOKEN = Path("/var/run/secrets/monitoring/token")


class Failure(Exception):
    """Only fixed, safe diagnostics may reach the console."""


class Transient(Failure):
    pass


def expired(signum: int, frame: FrameType | None) -> None:
    raise Failure("deadline timeout")


def trust() -> ssl.SSLContext:
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    try:
        ctx.load_verify_locations(cafile=str(CA))
    except OSError:
        raise Failure("monitoring CA unavailable or invalid") from None
    return ctx


def request(path: str, params: dict[str, object], timeout: float) -> object:
    ctx = trust()
    try:
        token = TOKEN.read_text(encoding="ascii").strip()
    except (OSError, UnicodeError):
        raise Failure("monitoring identity unavailable") from None
    if not token:
        raise Failure("monitoring identity unavailable")
    conn = http.client.HTTPSConnection("vmauth.monitoring.svc.cluster.local", 8427, timeout=timeout, context=ctx)
    headers = {"Authorization": "Bearer " + token}
    try:
        form = urllib.parse.urlencode(params, doseq=True)
        if path.endswith(("/query", "/query_range")):
            headers["Content-Type"] = "application/x-www-form-urlencoded"
            conn.request("POST", path, form, headers)
        else:
            conn.request("GET", path + ("?" + form if form else ""), headers=headers)
        res = conn.getresponse()
        if res.status in (502, 503, 504):
            raise Transient(f"backend unavailable (HTTP {res.status})")
        if res.status != 200:
            reason = {401: "authentication failed", 403: "authorization denied", 429: "rate limited"}.get(
                res.status, "query rejected"
            )
            raise Failure(f"{reason} (HTTP {res.status})")
        data = res.read(MAX_BYTES + 1)
        if len(data) > MAX_BYTES:
            raise Failure("Response exceeds 1 MiB; narrow the query or time range")
        if isinstance(res.length, int) and res.length > 0:
            raise Failure("incomplete response")
        if path.startswith("/victorialogs/"):
            return [json.loads(line) for line in data.splitlines() if line.strip()]
        return json.loads(data)
    finally:
        conn.close()


PROM = "/prometheus/api/v1/"


def fetch(deadline: float, path: str, **params: object) -> object:
    for attempt in range(2):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise Failure("deadline timeout")
        try:
            return request(path, params, min(remaining, 13.0))
        except ssl.SSLError:
            raise Failure("TLS verification or handshake failed") from None
        except TimeoutError:
            raise Failure("request timeout") from None
        except (Transient, OSError, http.client.RemoteDisconnected) as exc:
            if attempt or deadline - time.monotonic() < 0.5:
                raise Failure(str(exc) if isinstance(exc, Transient) else "backend unreachable") from None
            time.sleep(random.uniform(0.1, 0.25))
    raise Failure("backend unavailable")


def obj(value: object) -> dict[str, object]:
    if not isinstance(value, dict):
        raise TypeError
    return value


def array(value: object) -> list[object]:
    if not isinstance(value, list):
        raise TypeError
    return value


def text(value: object) -> str:
    if not isinstance(value, str):
        raise TypeError
    return value


def count(value: object) -> int:
    if not re.fullmatch("[0-9]{1,20}", text(value)):
        raise ValueError
    return int(text(value))


def duration(value: str) -> int:
    m = re.fullmatch(r"([1-9][0-9]{0,5})([smhd])", value)
    if m:
        seconds = int(m[1]) * {"s": 1, "m": 60, "h": 3600, "d": 86400}[m[2]]
        if seconds <= 7 * 86400:
            return seconds
    raise argparse.ArgumentTypeError("use 30s, 5m, 1h or 1d (maximum 7d)")


def limit(value: str) -> int:
    if not 1 <= int(value) <= 100:
        raise argparse.ArgumentTypeError("limit must be 1..100")
    return int(value)


def prom(deadline: float, path: str, **params: object) -> object:
    response = obj(fetch(deadline, PROM + path, **params))
    if response["status"] != "success":
        raise Failure("Prometheus query failed")
    if response.get("warnings") == ["results truncated due to limit"] and "limit" in params:
        print("Prometheus truncated results at the requested limit", file=sys.stderr)
    elif response.get("warnings"):
        raise Failure("Prometheus issued warnings; result may be partial")
    return response["data"]


def sample(value: object, histogram: bool = False) -> str:
    stamp, point = array(value)
    if not isinstance(stamp, (float, int)):
        raise TypeError
    if histogram:
        return "histogram count=" + text(obj(point)["count"])
    return text(point)


def series(row: dict[str, object]) -> str:
    labels = " ".join(f"{key}={text(value)}" for key, value in obj(row["metric"]).items())
    parts = []
    for key in ("value", "histogram", "values", "histograms"):
        if key not in row:
            continue
        hist = key.startswith("histogram")
        if key.endswith("s"):
            points = [sample(item, hist) for item in array(row[key])]
            parts.append(f"{len(points)} samples; first={points[0]} last={points[-1]}")
        else:
            parts.append(sample(row[key], hist))
    if not parts:
        raise ValueError
    return " ".join([labels, *parts]).strip()


LOGS = "/victorialogs/select/logsql/query"


def query(deadline: float, args: argparse.Namespace) -> list[object]:
    params: dict[str, object]
    cmd = args.cmd
    if cmd == "logs":
        params = {"query": args.query, "start": f"-{args.since}s", "end": "now", "limit": args.limit}
        if args.namespace:
            params["extra_filters"] = "namespace:=" + json.dumps(args.namespace)
        return array(fetch(deadline, LOGS, **params))
    if cmd in AM:
        params = {}
        if getattr(args, "severity", None):
            params["filter"] = "severity=" + args.severity
        return array(fetch(deadline, "/alertmanager/api/v2/" + AM[cmd], **params))
    if cmd == "prom":
        params = {"query": args.query, "limit": args.limit, "timeout": "12s"}
        if args.since:
            now = int(time.time())
            params.update(start=now - args.since, end=now, step=args.step)
        data = obj(prom(deadline, "query_range" if args.since else "query", **params))
        if data["resultType"] in ("scalar", "string"):
            return [{"metric": {}, "value": data["result"]}]
        if data["resultType"] not in ("matrix", "vector"):
            raise ValueError
        return array(data["result"])
    path = "labels" if cmd == "labels" else f"label/{args.label}/values"
    params = {"limit": args.limit}
    if args.match:
        params["match[]"] = args.match
    return array(prom(deadline, path, **params))


SECRET = r"(?:password|passwd|secret|token|authorization|cookie|api[-_]?key|private[-_]?key|credentials?)"
SENSITIVE = re.compile(rf"(?i)(?:^|[^a-z0-9]|access|refresh|client|auth|id|session|bearer){SECRET}(?:$|[.\-\[])")
CREDENTIAL = re.compile(
    r"(?i)\b(?:bearer|basic)\s+\S+|\beyJ[\w-]+\.[\w-]+\.[\w-]+|://[^/\s]+@|\b(?:gh[pousr]_|github_pat_|glpat-|xox[baprs]-)\S+|-----BEGIN [^-]*PRIVATE KEY-----"
)
ASSIGN = re.compile(rf"(?i){SECRET}['\"]?(?:\s*[:=]|\s+\S)")


def scrub(value: str) -> str:
    return "[redacted]" if CREDENTIAL.search(value) or ASSIGN.search(value) else value


def clean(value: object) -> object:
    if isinstance(value, dict):
        return {scrub(k): "[redacted]" if SENSITIVE.search(k) else clean(v) for k, v in value.items()}
    if isinstance(value, list):
        return [clean(v) for v in value]
    return scrub(value) if isinstance(value, str) else value


class Snapshot(TypedDict):
    targets: dict[str, int] | None
    logs_5m: int | None
    active_alerts: dict[str, int] | None
    errors: dict[str, str]


BAD = (ValueError, TypeError, KeyError, IndexError, RecursionError, OverflowError, http.client.HTTPException)


def targets(deadline: float) -> dict[str, int]:
    data = obj(prom(deadline, "query", query='count_values("state", up)', timeout="5s"))
    if data.get("resultType", "vector") != "vector":
        raise ValueError
    counts: dict[str, int] = {}
    for raw in array(data["result"]):
        row = obj(raw)
        state = text(obj(row["metric"])["state"])
        if state not in ("0", "1") or state in counts:
            raise ValueError
        counts[state] = count(sample(row["value"]))
    if not sum(counts.values()):
        raise Failure("no scrape targets reported")
    return {"up": counts.get("1", 0), "down": counts.get("0", 0)}


def active_alerts(deadline: float) -> dict[str, int]:
    active: Counter[str] = Counter()
    for item in array(fetch(deadline, "/alertmanager/api/v2/alerts")):
        row = obj(item)
        state = obj(row["status"])["state"]
        if state not in ("active", "suppressed", "unprocessed"):
            raise ValueError
        if state == "active":
            active[text(obj(row["labels"]).get("severity", "unknown"))] += 1
    return dict(active)


def health(deadline: float) -> Snapshot:
    result: Snapshot = {"targets": None, "logs_5m": None, "active_alerts": None, "errors": {}}
    for backend in ("prometheus", "victorialogs", "alertmanager"):
        try:
            end = min(deadline, time.monotonic() + 6)
            remaining = end - time.monotonic()
            if remaining <= 0:
                raise Failure("deadline timeout")
            signal.setitimer(signal.ITIMER_REAL, remaining)
            if backend == "prometheus":
                result["targets"] = targets(end)
            elif backend == "victorialogs":
                (row,) = array(fetch(end, LOGS, query="* | stats count()", start="-5m", end="now"))
                result["logs_5m"] = count(obj(row)["count(*)"])
            else:
                result["active_alerts"] = active_alerts(end)
        except Failure as err:
            result["errors"][backend] = str(err)
        except TimeoutError:
            result["errors"][backend] = "request timeout"
        except BAD:
            result["errors"][backend] = "malformed response"
        finally:
            signal.setitimer(signal.ITIMER_REAL, 0)
    return result


def status(snapshot: Snapshot, check: bool) -> int:
    alerts = snapshot["active_alerts"]
    scrapes = snapshot["targets"]
    if snapshot["errors"] or alerts is None or scrapes is None or snapshot["logs_5m"] is None:
        return 3
    if not check:
        return 0
    if scrapes["down"] or alerts.get("critical"):
        return 2
    return int(not snapshot["logs_5m"] or bool(alerts.get("warning")))


def summary(cmd: str, value: object) -> str:
    if cmd in ("labels", "values", "metrics"):
        return text(value)
    row = obj(value)
    if cmd == "prom":
        return series(row)
    if cmd == "alerts":
        labels = obj(row["labels"])
        return " ".join(
            text(v)
            for v in (
                labels.get("severity", "-"),
                labels.get("alertname", "-"),
                obj(row.get("status", {})).get("state"),
                labels.get("namespace"),
                labels.get("pod") or labels.get("instance"),
            )
            if v
        )
    if cmd == "groups":
        return f"{text(obj(row['receiver'])['name'])} {len(array(row['alerts']))} alerts {obj(row['labels'])}"
    if cmd == "receivers":
        return text(row["name"])
    if cmd == "silences":
        return (
            f"{text(obj(row['status'])['state'])} {text(row['id'])} ends={text(row['endsAt'])} {array(row['matchers'])}"
        )
    if "_msg" in row:
        return " ".join(str(row.get(k, "")) for k in ("_time", "namespace", "pod", "_msg")).strip()
    return " ".join(f"{k}={v}" for k, v in row.items())


class Parser(argparse.ArgumentParser):
    def error(self, message: str) -> Never:
        self.exit(64, "monitor: invalid arguments; use --help for usage" + chr(10))


def main(argv: list[str] | None = None) -> int:
    parser = Parser(
        prog="monitor",
        description=__doc__,
        epilog="Exit: 0 success, 3 incomplete or failed, 64 usage. See health --help for --check.",
    )
    subs = parser.add_subparsers(dest="cmd", required=True)
    common = Parser(add_help=False)
    common.add_argument("--json", action="store_true", help="emit JSON instead of text")
    common.add_argument("--limit", type=limit, default=20, help="rows, 1..100 (default 20)")
    for key in AM:
        sub = subs.add_parser(key, parents=[common], help="list Alertmanager " + key)
        if key == "alerts":
            sub.add_argument("--severity", help="exact severity label")
    sub = subs.add_parser("prom", parents=[common], help="instant PromQL, or range with --since")
    sub.add_argument("query")
    sub.add_argument("--since", type=duration, help="lookback, e.g. 1h (max 7d)")
    sub.add_argument("--step", type=duration, help="range resolution (default about 120 samples)")
    for key in ("metrics", "labels", "values"):
        sub = subs.add_parser(key, parents=[common], help="discover Prometheus " + key)
        sub.add_argument("--match", help="series selector, e.g. up")
        if key == "values":
            sub.add_argument("label")
        else:
            sub.set_defaults(label="__name__")
    sub = subs.add_parser("logs", parents=[common], help="LogsQL search or aggregation")
    sub.add_argument("query")
    sub.add_argument("--namespace", help="exact namespace filter")
    sub.add_argument("--since", type=duration, default=300, help="lookback (default 5m, max 7d)")
    sub = subs.add_parser("health", help="scrape targets, recent logs and active alerts")
    sub.add_argument("--json", action="store_true")
    sub.add_argument(
        "--check",
        action="store_true",
        help="0 healthy, 1 warning alert or zero logs, 2 critical alert or down targets, 3 incomplete (takes precedence). Without --check: 0 complete, 3 incomplete.",
    )
    args = parser.parse_args(argv)
    if args.cmd == "values" and not re.fullmatch(r"[a-zA-Z_][a-zA-Z_0-9]*", args.label):
        parser.error("invalid label name")
    if args.cmd == "prom":
        if args.step and not args.since:
            parser.error("--step requires --since")
        if args.since:
            args.step = args.step or (args.since + 119) // 120
            if args.since // args.step >= 1000:
                parser.error("increase --step to stay within 1000 samples per series")
    previous = signal.signal(signal.SIGALRM, expired)
    try:
        deadline = time.monotonic() + 18
        if args.cmd == "health":
            snapshot = health(deadline)
            result = obj(clean(snapshot))
            if args.json:
                print(json.dumps(result))
            else:
                for key, value in result.items():
                    print(f"{key}: {json.dumps(value)}")
            return status(snapshot, args.check)
        signal.setitimer(signal.ITIMER_REAL, 18)
        rows = query(deadline, args)
        if len(rows) > args.limit:
            print(f"Showing {args.limit} of {len(rows)} returned rows", file=sys.stderr)
        rows = array(clean(rows[: args.limit]))
        lines = [summary(args.cmd, item) for item in rows]
        if args.json:
            print(json.dumps(rows, allow_nan=False))
        elif not rows:
            print("No results")
        else:
            for line in lines:
                print("".join(c if c.isprintable() else " " for c in line[:500]))
        return 0
    except Failure as err:
        print(f"monitor: {err}", file=sys.stderr)
    except BAD:
        print("monitor: malformed response", file=sys.stderr)
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, previous)
    return 3


if __name__ == "__main__":
    sys.exit(main())
