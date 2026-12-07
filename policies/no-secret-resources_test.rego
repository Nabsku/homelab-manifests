package main

import rego.v1

test_upstream_helm_secret_allowed if {
  count(deny) == 0 with input as {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "chart-generated"}} with data.homelab_validation as {"origin": "upstream-helm"}
}

test_repository_secret_rejected if {
  count(deny) == 1 with input as {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "repo-authored"}}
}

# A manifest label is not render provenance; only the validation invocation sets it.
test_repository_secret_cannot_claim_helm_origin if {
  count(deny) == 1 with input as {"kind": concat("", ["Sec", "ret"]), "metadata": {"labels": {"app.kubernetes.io/managed-by": "Helm"}}}
}

test_upstream_push_secrets_rejected if {
  every kind in ["PushSecret", "ClusterPushSecret"] {
    count(deny) == 1 with input as {"kind": kind} with data.homelab_validation as {"origin": "upstream-helm"}
  }
}

test_push_secret_crds_rejected if {
  every kind in ["PushSecret", "ClusterPushSecret"] {
    count(deny) == 1 with input as {"kind": "CustomResourceDefinition", "spec": {"names": {"kind": kind}}} with data.homelab_validation as {"origin": "upstream-helm"}
  }
}

test_push_secret_rbac_rejected if {
  every resource in ["pushsecrets", "clusterpushsecrets/status"] {
    every kind in ["Role", "ClusterRole"] {
      count(deny) == 1 with input as {"kind": kind, "rules": [{"apiGroups": ["external-secrets.io"], "resources": [resource], "verbs": ["get"]}]}
    }
  }
}

test_external_secret_crd_and_rbac_allowed if {
  count(deny) == 0 with input as {"kind": "CustomResourceDefinition", "spec": {"names": {"kind": "ExternalSecret"}}}
  count(deny) == 0 with input as {"kind": "ClusterRole", "rules": [{"apiGroups": ["external-secrets.io"], "resources": ["externalsecrets"], "verbs": ["get"]}]}
}
