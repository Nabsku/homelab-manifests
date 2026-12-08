package main

import rego.v1

digest := "sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

pod(field, image) := {
  "kind": "Deployment",
  "spec": {"template": {"spec": {field: [{"name": "app", "image": image}]}}},
}

cluster(image) := {
  "apiVersion": "postgresql.cnpg.io/v1",
  "kind": "Cluster",
  "spec": {"imageName": image},
}

test_tagged_digest_accepted if {
  count(deny) == 0 with input as pod("containers", sprintf("registry.invalid:5000/team/app:v1@%s", [digest]))
  count(deny) == 0 with input as pod("initContainers", sprintf("example.invalid/app:v1@%s", [digest]))
  count(deny) == 0 with input as pod("ephemeralContainers", sprintf("app:v1@%s", [digest]))
  count(deny) == 0 with input as cluster(sprintf("example.invalid/postgresql:18@%s", [digest]))
}

test_missing_digest_rejected if {
  count(deny) == 1 with input as pod("containers", "example.invalid/app:v1")
  count(deny) == 1 with input as cluster("example.invalid/postgresql:18")
}

test_missing_tag_rejected if {
  count(deny) == 1 with input as pod("initContainers", sprintf("registry.invalid:5000/team/app@%s", [digest]))
  count(deny) == 1 with input as cluster(sprintf("example.invalid/postgresql@%s", [digest]))
}

test_duplicate_digest_rejected if {
  count(deny) == 1 with input as pod("ephemeralContainers", sprintf("example.invalid/app:v1@%s@%s", [digest, digest]))
}
