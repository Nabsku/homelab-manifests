package main

import rego.v1

test_repository_secret_rejected if {
  count(deny) == 1 with input as {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "repo-authored"}}
}

test_external_secret_allowed if {
  count(deny) == 0 with input as {"apiVersion": "external-secrets.io/v1", "kind": "ExternalSecret", "metadata": {"name": "from-store"}}
}
