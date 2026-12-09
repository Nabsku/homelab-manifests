package main

import rego.v1

# Runs with --combine on repository files, so input is a list of {path, contents} documents.

# Charts and External Secrets create Secrets in the cluster, so this rule checks repository files only.
deny contains message if {
  some document in input
  document.contents.kind == "Secret"
  message := sprintf("%s: repository-authored Kubernetes Secret resources are prohibited; use an ExternalSecret", [document.path])
}

cluster_resources contains resource if {
  some document in input
  document.path == "cluster/kustomization.yaml"
  some resource in document.contents.resources
}

applications contains document if {
  some document in input
  startswith(document.path, "cluster/applications/")
  document.contents.kind == "Application"
}

deny contains message if {
  some document in applications
  not trim_prefix(document.path, "cluster/") in cluster_resources
  message := sprintf("%s: Application is not listed in cluster/kustomization.yaml", [document.path])
}

project_names contains document.contents.metadata.name if {
  some document in input
  startswith(document.path, "cluster/projects/")
  document.contents.kind == "AppProject"
}

deny contains message if {
  some document in applications
  not document.contents.spec.project in project_names
  message := sprintf("%s: AppProject %q has no file in cluster/projects/", [document.path, document.contents.spec.project])
}
