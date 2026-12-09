package main

import rego.v1

# Runs on repository files only: charts and External Secrets create Secrets in the cluster.
deny contains message if {
  input.kind == "Secret"
  message := "repository-authored Kubernetes Secret resources are prohibited; use an ExternalSecret"
}
