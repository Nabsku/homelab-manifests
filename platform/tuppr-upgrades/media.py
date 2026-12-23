"""Release the shared media volume for Talos maintenance and restore its consumers."""

import argparse
import json
import ssl
import time
from http.client import HTTPException
from pathlib import Path
from urllib.request import Request, urlopen

SA = Path("/var/run/secrets/kubernetes.io/serviceaccount")
APPS = ("bazarr", "bookshelf", "jellyfin", "radarr", "sabnzbd", "sonarr")
DEPLOYMENTS = "/apis/apps/v1/namespaces/sabnzbd/deployments/"
CLAIM = "/api/v1/namespaces/sabnzbd/persistentvolumeclaims/media-library-v2"
LONGHORN = "/apis/longhorn.io/v1beta2/namespaces/longhorn-system/"
POLICY = LONGHORN + "settings/node-drain-policy"
VOLUMES = LONGHORN + "volumes/"
UPGRADE = "/apis/tuppr.home-operations.com/v1alpha1/talosupgrades/cluster"


def request(path, body=None):
    req = Request(
        "https://kubernetes.default.svc" + path,
        headers={
            "Authorization": "Bearer " + (SA / "token").read_text().strip(),
        },
    )
    if body is not None:
        req.method = "PATCH"
        req.add_header("Content-Type", "application/apply-patch+yaml")
        req.data = json.dumps(body).encode()
    context = ssl.create_default_context(cafile=str(SA / "ca.crt"))
    with urlopen(req, context=context, timeout=10) as response:
        return json.load(response)


def scale(name, deployment, replicas):
    # A merge patch loses scale ownership at zero. Apply only replicas, guarded
    # by the version we inspected. Argo CD ignores only the stop manager.
    manager = "tuppr-media-stop" if replicas == 0 else "tuppr-media-restore"
    request(
        DEPLOYMENTS + name + "/scale?fieldManager=" + manager + "&force=true",
        {
            "apiVersion": "autoscaling/v1",
            "kind": "Scale",
            "metadata": {
                "name": name,
                "namespace": "sabnzbd",
                "resourceVersion": deployment["metadata"]["resourceVersion"],
            },
            "spec": {"replicas": replicas},
        },
    )
    print(f"{name}: scaled to {replicas}")


def stop():
    policy = request(POLICY)["value"]
    if policy != "allow-if-replica-is-stopped":
        raise RuntimeError(f"Expected node-drain-policy allow-if-replica-is-stopped, got {policy}")
    volume = VOLUMES + request(CLAIM)["spec"]["volumeName"]
    request(volume)
    deployments = {name: request(DEPLOYMENTS + name) for name in APPS}
    for name, deployment in deployments.items():
        replicas = deployment["spec"]["replicas"]
        if replicas not in (0, 1):
            raise RuntimeError(f"{name}: expected 0 or 1 replicas, got {replicas}")
    for name, deployment in deployments.items():
        if deployment["spec"]["replicas"] == 1:
            scale(name, deployment, 0)

    # Tuppr bounds the wait with the hook Job's activeDeadlineSeconds.
    while (state := request(volume)["status"]["state"]) != "detached":
        print(f"Waiting for media-library-v2 to detach: {state}")
        time.sleep(4)
    print("media-library-v2 detached")


def finished():
    upgrade = request(UPGRADE)
    status = upgrade.get("status", {})
    return status.get("observedGeneration") == upgrade["metadata"]["generation"] and status.get("phase") in (
        "Completed",
        "Failed",
    )


def recover():
    if finished():
        restore(recovery=True)


def restore(*, recovery=False):
    errors = []
    for name in APPS:
        try:
            deployment = request(DEPLOYMENTS + name)
            if deployment["spec"]["replicas"] != 0:
                continue
            if any(
                entry["manager"] == "tuppr-media-stop" and "f:replicas" in entry["fieldsV1"].get("f:spec", {})
                for entry in deployment["metadata"]["managedFields"]
            ):
                # A new run can start between the scheduled check and this read.
                if recovery and not finished():
                    break
                scale(name, deployment, 1)
        except (OSError, HTTPException, KeyError, ValueError) as error:
            error.add_note(f"restoring {name}")
            errors.append(error)
    if errors:
        raise ExceptionGroup("Media restoration failed", errors)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    actions = {"stop": stop, "restore": restore, "recover": recover}
    parser.add_argument("action", choices=actions)
    actions[parser.parse_args().action]()
