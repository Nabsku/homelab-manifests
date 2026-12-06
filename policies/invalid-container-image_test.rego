package main

import rego.v1

test_duplicate_digest_in_init_container_rejected if {
  digest := "sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  workload := {
    "kind": "Deployment",
    "spec": {"template": {"spec": {
      "initContainers": [{"name": "init", "image": sprintf("example.invalid/app:v1@%s@%s", [digest, digest])}],
      "containers": [{"name": "app", "image": sprintf("example.invalid/app:v1@%s", [digest])}],
    }}},
  }
  count(deny) == 1 with input as workload
}
