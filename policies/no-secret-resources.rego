package main

import rego.v1

deny contains message if {
  input.kind == "Secret"
  not upstream_helm_render
  message := "repository-authored Kubernetes Secret resources are prohibited"
}

deny contains message if {
  input.kind in {"PushSecret", "ClusterPushSecret"}
  message := "External Secrets write-back is prohibited"
}

deny contains message if {
  input.kind == "CustomResourceDefinition"
  input.spec.names.kind in {"PushSecret", "ClusterPushSecret"}
  message := "External Secrets write-back CRDs are prohibited"
}

deny contains message if {
  input.kind in {"Role", "ClusterRole"}
  some rule in input.rules
  some resource in rule.resources
  lower(split(resource, "/")[0]) in {"pushsecrets", "clusterpushsecrets"}
  message := "RBAC for External Secrets write-back is prohibited"
}

# Validation sets this out-of-band only for freshly fetched pinned chart renders.
# Never trust a label/annotation in the resource itself as proof of origin.
upstream_helm_render if {
  data.homelab_validation.origin == "upstream-helm"
}
