"""Prepare and run an Argo CD replay from the trusted checkout."""

import argparse
import json
import os
import shutil
import signal
import subprocess
import tempfile
from pathlib import Path

from baseline import MONITORING, MONITORS, blob, monitor_crd, rendered_monitor
from offsite.commands import read as output
from offsite.commands import run
from offsite.selection import (
    CNPG,
    Replay,
    Revisions,
    Selection,
    commit,
    git,
    selections,
)

HERE = Path(__file__).parent
LOCAL = "file:///tmp/replay.git"


def archive(dest: Path, rev: str, *paths: str) -> None:
    run("tar", "-x", "-C", dest, data=git("archive", rev, *paths))


def build(path: Path) -> bytes:
    return output("kustomize", "build", "--enable-helm", path)


def build_source(rev: str, path: str) -> bytes:
    # Keep downloaded charts and their bundled tests out of Chainsaw discovery.
    with tempfile.TemporaryDirectory() as source:
        archive(Path(source), rev, path)
        return build(Path(source) / path)


def emit(value: str) -> None:
    if dest := os.getenv("GITHUB_OUTPUT"):
        with open(dest, "a") as stream:
            print(value, file=stream)


def record(report: Path, line: str) -> None:
    with (report / "revisions.txt").open("a") as stream:
        print(line, file=stream)


def rendered_pair(work: Path, report: Path, path: str, revs: Revisions) -> tuple[str, str]:
    # Wrap the exact blobs in Kustomizations so Argo CD can apply the kind patches.
    repo = work / "replay"
    run("git", "init", "-q", repo)
    (repo / path).mkdir(parents=True)
    (repo / path / "kustomization.yaml").write_text("resources: [manifest.yaml]\n")
    manifest = f"{path}/manifest.yaml"
    compare = work / "compare"
    patches = report / "replay.yaml"
    if patches.exists():
        compare.mkdir()
        (compare / "kustomization.yaml").write_bytes(
            output("yq", '.kustomize | .resources = ["manifest.yaml"]', patches)
        )

    identity = ["-c", "user.name=replay", "-c", "user.email=replay@example.invalid"]

    def snapshot(rev: str) -> tuple[str, bytes | None]:
        patched = None
        data = git("cat-file", "blob", f"{rev}:{manifest}")
        (repo / manifest).write_bytes(data)
        if patches.exists():
            (compare / "manifest.yaml").write_bytes(data)
            patched = output("kustomize", "build", compare)
        run("git", "add", path, cwd=repo)
        run("git", *identity, "commit", "--no-gpg-sign", "-qm", rev, cwd=repo)
        original = blob(rev, manifest)
        if output("git", "-C", repo, "rev-parse", f"HEAD:{manifest}").decode().strip() != original:
            raise ValueError(f"{rev}:{manifest}: replay blob mismatch")
        sha = output("git", "-C", repo, "rev-parse", "HEAD").decode().strip()
        record(report, f"original={rev} blob={original} replay={sha}")
        return sha, patched

    base, before = snapshot(revs.base)
    head, after = snapshot(revs.head)
    if before is not None and before == after:
        output("yq", "-e", 'select(.kind == "Deployment") | .metadata.name', "-", data=before)
        message = f"{path}: no testable changes after replay patches; upgrade skipped"
        record(report, message)
        print(message)
        raise SystemExit(0)
    return base, head


def overrides(work: Path, report: Path, selected: Selection, head: str, bootstrap: str, rendered: bool) -> None:
    app, _, values = selected
    path = app["path"]
    if rendered:
        manifest = git("show", f"{head}:{path}/manifest.yaml")
    else:
        spec = values.get("spec")
        if not isinstance(spec, dict) or not any(
            spec.get(key) is not None for key in ("ignoreDifferences", "syncPolicy")
        ):
            return
        manifest = build_source(head, path)
    rollouts = output("yq", "-o=json", "-N", 'select(.kind == "Rollout")', "-", data=manifest)
    inputs = ["--arg", "namespace", app["namespace"], "--argjson", "app", json.dumps(values)]
    config = output("jq", "-se", *inputs, "-f", HERE / "rollouts.jq", data=rollouts)
    file = report / "rollouts.json"
    file.write_bytes(config)
    os.environ["ROLLOUTS_JSON"] = str(file)
    patch = ".spec.steps[0].try[0].apply.resource.spec *= load(strenv(ROLLOUTS_JSON)).overrides"
    run("yq", "-i", patch, work / "chainsaw-test.yaml")
    if json.loads(config)["rollouts"]:
        emit("rollouts=true")
        shutil.copy(HERE / "check-rollouts.sh", work)
        with tempfile.TemporaryDirectory() as source:
            archive(Path(source), bootstrap, "platform/argo-rollouts")
            chart = Path(source) / "platform/argo-rollouts"
            run(
                "yq",
                "-i",
                'del(.controller.trafficRouterPlugins, .controller.metrics, .controller.deploymentAnnotations."monitoring.homeops.wahner.dev/prometheus-query")',
                chart / "values.yaml",
            )
            run(
                "yq",
                "-i",
                "del(.resources, .configurations, .configMapGenerator, .components, .patches)",
                chart / "kustomization.yaml",
            )
            (work / "rollouts.yaml").write_bytes(build(chart))


def controller_image(rev: str, component: str, rendered: bool) -> str:
    if rendered:
        data = git("show", f"{rev}:{CNPG}/manifest.yaml")
        query = 'select(.kind == "Deployment" and .metadata.name == "cloudnative-pg") | .spec.template.spec.containers[] | select(.name == "manager") | .image'
    else:
        data = git("show", f"{rev}:platform/{component}/values.yaml")
        query = '(.controller.image // .image) | .repository + ":" + .tag'
    return output("yq", "-er", "-N", query, "-", data=data).decode().strip()


def install(work: Path, namespace: str, bundle: bool) -> None:
    def ready(ns: str, resource: str) -> None:
        run("kubectl", "-n", ns, "rollout", "status", resource, "--timeout=3m")

    def apply(file: str) -> None:
        run("kubectl", "apply", "--server-side", "-f", work / file)

    for ns in dict.fromkeys(["argocd", "monitoring", namespace]):
        run("kubectl", "create", "namespace", ns)
    if (work / "rollouts.yaml").exists():
        run("kubectl", "create", "namespace", "argo-rollouts")
        apply("rollouts.yaml")
        ready("argo-rollouts", "deployment/argo-rollouts")
    if (work / "monitor-crd.yaml").exists():
        apply("monitor-crd.yaml")
    apply("bootstrap.yaml")
    if (work / "cnpg.yaml").exists():
        run("kubectl", "create", "namespace", "cnpg-system")
        data = output("yq", 'select(.kind != "PodMonitor")', work / "cnpg.yaml")
        run("kubectl", "-n", "cnpg-system", "apply", "--server-side", "-f", "-", data=data)
        ready("cnpg-system", "deployment/cloudnative-pg")
    ready("argocd", "statefulset/argocd-application-controller")
    run("kubectl", "wait", "--for=condition=Established", "crd/appprojects.argoproj.io", "crd/applications.argoproj.io")
    if bundle:
        ready("argocd", "deployment/argocd-repo-server")
        data = output("git", "-C", work / "replay", "bundle", "create", "-", "--all")
        clone = "cat > /tmp/replay.bundle; git clone --bare /tmp/replay.bundle /tmp/replay.git"
        target = ["-n", "argocd", "exec", "-i", "deploy/argocd-repo-server", "-c", "repo-server"]
        run("kubectl", *target, "--", "sh", "-ec", clone, data=data)
    run("kubectl", "--cache-dir=discovery", "apply", "-f", "cluster/projects", "-f", "application.yaml", cwd=work)


def execute(work: Path, report: Path, offsite: Path | None, namespace: str, args: list[str]) -> None:
    config = offsite or work / "config"
    os.environ["KUBECONFIG"] = str(config)
    name = "argo-upgrade-" + work.name.replace("_", "x")
    cluster = ["cluster", "--name", name, "--kubeconfig", str(config)]
    try:
        if not offsite:
            run("kind", "create", *cluster)
        install(work, namespace, (work / "replay").exists())
        junit = ["--report-format", "JUNIT-STEP", "--report-path", report]
        run("chainsaw", "test", "--test-dir", ".", "--namespace", "argocd", "--skip-delete", *args, *junit, cwd=work)
    except BaseException:
        if config.is_file() and config.stat().st_size:
            for name, query in [
                ("status", ["pods", "-A", "-o", "wide"]),
                ("applications", ["applications", "-A", "-o", "wide"]),
                ("events", ["events", "-A", "--sort-by=.metadata.creationTimestamp"]),
            ]:
                with (report / f"{name}.txt").open("wb") as stream:
                    subprocess.run(["kubectl", "get", *query], stdout=stream, check=False)
        raise
    finally:
        if not offsite:
            run("kind", "delete", *cluster)


def prepare_app(
    work: Path, report: Path, revs: Revisions, selected: Selection, bootstrap: str, rendered: bool, offsite: bool
) -> list[str]:
    app = selected.app
    component = app["name"]
    base, head = revs.base, revs.head
    test = work / "chainsaw-test.yaml"
    shutil.copy(HERE / "replay.yaml", test)
    project = f"cluster/projects/{component}.yaml"
    (work / project).write_bytes(git("show", f"{bootstrap if rendered else head}:{project}"))
    path, namespace = app["path"], app["namespace"]
    print(f"{path} ({'rendered' if rendered else 'source'}): {head}", flush=True)
    record(report, f"path={path}")
    (report / "app.yaml").write_bytes(selected.raw)
    args = ["--values", str(report / "app.yaml"), "--set-string", f"path={path},namespace={namespace}"]
    patches = Path(path, "replay.yaml")
    if patches.is_file():
        shutil.copy(patches, report)
        args.extend(["--values", str(report / "replay.yaml")])
    if path == "apps/paperless":
        if offsite:
            run("yq", "-i", '.spec.steps[] |= with(select(.name == "install"); .timeouts.assert = "5m")', test)
        # Rendered upgrades use the operator deployed at the production baseline.
        cnpg = git("show", f"{base}:{CNPG}/manifest.yaml") if rendered else build_source(bootstrap, CNPG)
        (work / "cnpg.yaml").write_bytes(cnpg)
    if path == "platform/cert-manager":
        policy = "platform/approver-policy"
        approver = git("show", f"{base}:{policy}/manifest.yaml") if rendered else build_source(bootstrap, policy)
        signer = (
            'with(select(.kind == "ClusterRole") | .rules[] | select(.resources[0] == "signers"); '
            '.resourceNames = ["issuers.cert-manager.io/default.replay"])'
        )
        (work / "approver.yaml").write_bytes(output("yq", signer, "-", data=approver))
    checks = [(HERE / "checks" / component, "check")]
    if offsite:
        checks.append((HERE / "offsite" / component / "check", "check-offsite"))
    for source, target in checks:
        for suffix in (".sh", ".py", ".js"):
            probe = source.parent / (source.name + suffix)
            if probe.is_file():
                shutil.copy(probe, work / (target + suffix))
    overrides(work, report, selected, head, bootstrap, rendered)
    if rendered:
        base, head = rendered_pair(work, report, path, revs)
        source = '(.spec.sourceRepos[] | select(. == "https://github.com/Nabsku/homelab-manifests.git"))'
        run("yq", "-i", f'{source} = "{LOCAL}"', work / project)
        args.extend(["--set-string", f"repoURL={LOCAL},initial={base}"])
    else:
        args.extend(["--set-string", f"initial={head}"])
        run("yq", "-i", 'del(.spec.steps[] | select(.name == "upgrade"))', test)
    return [*args, "--set-string", f"baseline={base},candidate={head}"]


def prepare_controller(work: Path, revs: Revisions, component: str, bootstrap: str, rendered: bool) -> list[str]:
    base, head = revs.base, revs.head
    test = work / "chainsaw-test.yaml"
    shutil.copy(HERE / f"{component}.yaml", test)
    project = f"cluster/projects/{component}.yaml"
    (work / project).write_bytes(git("show", f"{bootstrap}:{project}"))
    before, after = (controller_image(rev, component, rendered) for rev in (base, head))
    print(f"{component}: {base} ({before}) -> {head} ({after})", flush=True)
    args = ["--set-string", f"baselineImage={before},candidateImage={after}"]
    (work / "candidate-project.yaml").write_bytes(git("show", f"{bootstrap if rendered else head}:{project}"))
    if rendered:
        source = '(.spec.steps[].try[] | select(.create.resource.kind == "Application") | .create.resource.spec.source)'
        run("yq", "-i", source + ' |= (del(.kustomize) | .directory.include = "manifest.yaml")', test)
    if component == "argocd":
        url = output("yq", "-er", ".configs.cm.url", "-", data=git("show", f"{head}:platform/argocd/values.yaml"))
        args.extend(["--set-string", f"candidateURL={url.decode().strip()}"])
    return [*args, "--set-string", f"baseline={base},candidate={head}"]


def replay(work: Path, revs: Revisions, component: str, rendered: bool, offsite: Path | None) -> None:
    base, head = revs.base, revs.head
    selected = None
    if component.startswith(("apps/", "platform/")):
        apps = selections(revs, rendered=rendered)
        selected = next((item for item in apps if item.app["path"] == component), None)
        if not selected:
            raise SystemExit(f"No supported replay selected for {component}")
    elif component == "cloudnative-pg-promotion":
        component, rendered = "cloudnative-pg", True
        file = f"{CNPG}/manifest.yaml"
        if blob(base, file) == blob(head, file):
            raise SystemExit(f"No rendered change in {file}")
    elif component not in ("argocd", "cloudnative-pg") or rendered:
        raise SystemExit(f"Unsupported component: {component}")

    report = Path(tempfile.mkdtemp())
    print(f"Report directory: {report}", flush=True)
    emit(f"report={report}")
    if offsite:
        enrolled = selected and selected.app["replay"] == Replay.OFFSITE and rendered
        if not (enrolled and offsite.is_absolute() and offsite.is_file() and offsite.stat().st_size):
            raise SystemExit("Expected a disposable kubeconfig for an enrolled offsite replay")
        os.environ["REPLAY_REPORT"] = str(report)

    bootstrap = commit("HEAD") if selected or rendered else base
    if selected or rendered:
        record(report, f"base={base}\ncandidate={head}\nbootstrap={bootstrap}")
        kind = MONITORS.get(component if selected else f"platform/{component}")
        if kind:
            crd = rendered_monitor(base, kind) if rendered else monitor_crd(build_source(bootstrap, MONITORING), kind)
            (work / "monitor-crd.yaml").write_bytes(crd)
    archive(work, bootstrap, "platform/argocd", "cluster/applications/argocd.yaml", "cluster/projects/argocd.yaml")
    if selected:
        namespace = selected.app["namespace"]
        args = prepare_app(work, report, revs, selected, bootstrap, rendered, bool(offsite))
    else:
        namespace = "argocd"
        args = prepare_controller(work, revs, component, bootstrap, rendered)

    overlay = HERE / "overlay.yaml"
    query = f'.spec.source.targetRevision = "{bootstrap}" | .spec.source.kustomize = load("{overlay}")'
    (work / "application.yaml").write_bytes(output("yq", query, work / "cluster/applications/argocd.yaml"))
    with (work / "platform/argocd/kustomization.yaml").open("ab") as stream:
        stream.write(overlay.read_bytes())
    (work / "bootstrap.yaml").write_bytes(build(work / "platform/argocd"))
    execute(work, report, offsite, namespace, args)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base")
    parser.add_argument("head")
    parser.add_argument("component")
    parser.add_argument("mode", choices=("source", "rendered"), nargs="?", default="source")
    parser.add_argument("offsite", nargs="?", type=Path)
    cli = parser.parse_args()
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    with tempfile.TemporaryDirectory(prefix="replay-") as directory:
        replay(Path(directory), Revisions(cli.base, cli.head), cli.component, cli.mode == "rendered", cli.offsite)
