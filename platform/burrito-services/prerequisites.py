"""Only admit Zitadel applies after reconciliation of the matching Infisical inputs."""

import json
import os
import ssl
from pathlib import Path
from urllib.request import Request, urlopen


def github(path):
    with urlopen("https://api.github.com/repos/Nabsku/homelab-manifests/" + path) as response:
        return json.load(response)


def kubernetes(path):
    sa = Path("/var/run/secrets/kubernetes.io/serviceaccount")
    request = Request("https://kubernetes.default.svc/" + path, headers={
        "Authorization": "Bearer " + (sa / "token").read_text().strip()
    })
    with urlopen(request, context=ssl.create_default_context(cafile=str(sa / "ca.crt"))) as response:
        return json.load(response)


def inputs(revision):
    tree = github(f"git/trees/{revision}?recursive=1")
    if tree["truncated"]:
        raise SystemExit("Incomplete Git tree; cannot verify Infisical inputs")
    paths = ("terraform/infisical", "terraform/zitadel/oidc-folders.json", ".github/workflows/infisical.yml")
    entries = {item["path"]: item["sha"] for item in tree["tree"]}
    return [entries[path] for path in paths]


def check(revision):
    run, = github("actions/workflows/infisical.yml/runs?branch=main&per_page=1")["workflow_runs"]
    if run["conclusion"] != "success" or run["event"] not in ("push", "workflow_dispatch"):
        raise SystemExit(f"Infisical run {run['id']} is {run['conclusion'] or run['status']}; reconcile Infisical first")
    jobs = github(f"actions/runs/{run['id']}/attempts/{run['run_attempt']}/jobs")["jobs"]
    if not any(step["name"] == "Infisical prerequisites ready" and step["conclusion"] == "success"
               for job in jobs for step in job["steps"]):
        raise SystemExit("No completed Infisical apply or clean plan; finish the Infisical workflow")
    if revision != run["head_sha"] and inputs(revision) != inputs(run["head_sha"]):
        raise SystemExit("Infisical inputs changed; reconcile Infisical on main first")
    if github("git/ref/heads/main")["object"]["sha"] != revision:
        raise SystemExit("Stale Zitadel revision; plan again on main")


def main():
    if os.environ["ACTION"] == "plan":
        return
    name, uid = os.environ["RUN_NAME"], os.environ["RUN_UID"]
    if not name or not uid:
        raise SystemExit("Missing TerraformRun owner annotations")
    runs = "apis/config.terraform.padok.cloud/v1alpha1/namespaces/burrito-services/terraformruns/"
    apply = kubernetes(runs + name)
    spec = apply["spec"]
    if apply["metadata"]["uid"] != uid or spec["action"] != "apply":
        raise SystemExit("Expected an apply owned by the current TerraformRun")
    plan = kubernetes(runs + spec["artifact"]["run"])
    revision = spec["layer"]["revision"]
    if (plan["spec"]["action"] != "plan" or plan["spec"]["layer"]["name"] != "zitadel"
            or plan["status"]["state"] != "Succeeded" or plan["status"]["commit"] != revision):
        raise SystemExit("Expected a successful Zitadel plan matching the apply revision")
    check(revision)


if __name__ == "__main__":
    main()
