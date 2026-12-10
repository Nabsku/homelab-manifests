package rendered

import rego.v1

secret := {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "generated", "namespace": "demo"}}

test_secret_payload_rejected if {
  count(deny) == 1 with input as object.union(secret, {"data": {"password": "cGFzc3dvcmQ="}})
}

test_empty_secret_allowed if {
  count(deny) == 0 with input as secret
}

test_annotated_secret_allowed if {
  count(deny) == 0 with input as object.union(secret, {"metadata": {"annotations": {"homelab.wahner.dev/public-secret-reason": "Routing configuration only."}}, "stringData": {"config.yaml": "route: {}"}})
}
