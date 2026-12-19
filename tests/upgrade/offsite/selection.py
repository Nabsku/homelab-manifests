"""Select changes using enrollment from the trusted checkout, never the proposal."""

import argparse
import json
import subprocess
from enum import StrEnum
from pathlib import Path
from typing import NamedTuple, TypedDict

CNPG = "platform/cloudnative-pg"


class Replay(StrEnum):
    LOCAL = "local"
    OFFSITE = "offsite"


class Application(TypedDict):
    path: str
    name: str
    namespace: str
    replay: Replay


def git(*args: str) -> bytes:
    return subprocess.check_output(["git", *args])


def commit(ref: str) -> str:
    return git("rev-parse", "--verify", "--end-of-options", ref + "^{commit}").decode().strip()


class Revisions:
    def __init__(self, base: str, head: str) -> None:
        self.base, self.head = commit(base), commit(head)
        diff = git("diff", "--name-only", "--no-renames", "-z", self.base, self.head)
        self.changed = set(diff.decode().split("\0")) - {""}


def document(data: bytes) -> dict[str, object]:
    value = json.loads(subprocess.check_output(["yq", "-o=json", ".", "-"], input=data))
    if not isinstance(value, dict):
        raise TypeError("Expected one YAML mapping")
    return value


def application(path: str, app: dict[str, object]) -> Application:
    name = app.get("name")
    spec = app.get("spec", {})
    if not isinstance(spec, dict) or not isinstance(spec.get("destination", {}), dict):
        raise TypeError(f"{path}: invalid application spec")
    destination = spec.get("destination", {})
    namespace = destination.get("namespace", name)
    if (
        app.keys() - {"name", "promotion", "replay", "spec"}
        or spec.keys() - {"destination", "ignoreDifferences", "syncPolicy"}
        or ("destination" in spec and destination != {"namespace": namespace})
        or not isinstance(name, str)
        or not isinstance(namespace, str)
    ):
        raise ValueError(f"{path}: unsupported application descriptor")
    patches = Path(path, "replay.yaml")
    if patches.is_file():
        config = document(patches.read_bytes())
        kustomize = config.get("kustomize")
        if (
            config.keys() != {"kustomize"}
            or not isinstance(kustomize, dict)
            or kustomize.keys() - {"patches"}
            or not isinstance(kustomize.get("patches", []), list)
        ):
            raise ValueError(f"{patches}: expected only Kustomize patches")
    return Application(path=path, name=name, namespace=namespace, replay=Replay(app["replay"]))


def supported_change(trusted: dict[str, object], proposed: dict[str, object]) -> bool:
    if trusted | {"replay": None} == proposed | {"replay": None}:
        return True

    # rollouts.jq validates the actual overrides. Identity and apply mode stay trusted.
    def identity(app: dict[str, object]) -> tuple[dict[str, object], bool]:
        spec = app.get("spec", {})
        if not isinstance(spec, dict) or not isinstance(spec.get("syncPolicy", {}), dict):
            raise TypeError("Invalid application sync policy")
        options = spec.get("syncPolicy", {}).get("syncOptions", [])
        fixed = {k: v for k, v in spec.items() if k not in ("ignoreDifferences", "syncPolicy")}
        return app | {"spec": fixed}, "ServerSideApply=true" in options

    spec = proposed.get("spec")
    return isinstance(spec, dict) and bool(spec.get("ignoreDifferences")) and identity(trusted) == identity(proposed)


class Selection(NamedTuple):
    app: Application
    raw: bytes
    values: dict[str, object]


def selections(revs: Revisions, *, rendered: bool) -> list[Selection]:
    if not rendered and not any(p.startswith(("apps/", "platform/", "cluster/")) for p in revs.changed):
        return []
    descriptors = sorted(p for root in ("apps", "platform") for p in Path(root).glob("*/app.yaml"))
    enrolled = subprocess.check_output(["yq", "-N", 'select(has("replay")) | filename', *descriptors], text=True)
    selected = []
    for descriptor in enrolled.splitlines():
        file = Path(descriptor)
        path = str(file.parent)
        raw = file.read_bytes()
        values = document(raw)
        app = application(path, values)
        if rendered:
            if f"{path}/manifest.yaml" not in revs.changed:
                continue
            for rev in (revs.base, revs.head):
                files = git("ls-tree", "--name-only", f"{rev}:{path}").decode().splitlines()
                if set(files) - {"README.md", "hydrator.metadata"} != {"manifest.yaml"}:
                    raise ValueError(f"{rev}:{path}: expected only manifest.yaml besides hydration metadata")
        else:
            template = f"cluster/applicationsets/{file.parts[0]}.yaml"
            if template in revs.changed:
                raise ValueError(f"{path}: changed Application template is unsupported")
            if f"cluster/projects/{app['name']}.yaml" not in revs.changed and not any(
                p.startswith((path + "/", "platform/argocd/")) for p in revs.changed
            ):
                continue
            if descriptor in revs.changed:
                raw = git("show", f"{revs.head}:{descriptor}")
                proposed = document(raw)
                if not supported_change(values, proposed):
                    raise ValueError(f"{path}: changed Application descriptor is unsupported")
                values = proposed
        selected.append(Selection(app, raw, values))
    return selected


def applications(revs: Revisions, *, rendered: bool) -> list[Application]:
    return [item.app for item in selections(revs, rendered=rendered)]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base")
    parser.add_argument("head")
    parser.add_argument("mode", choices=("source", "rendered"), nargs="?", default="source")
    args = parser.parse_args()
    apps = applications(Revisions(args.base, args.head), rendered=args.mode == "rendered")
    print(json.dumps(apps, separators=(",", ":")))
