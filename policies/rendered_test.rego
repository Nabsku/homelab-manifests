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

strategy(environment) := {"apiVersion": "promoter.argoproj.io/v1alpha1", "kind": "PromotionStrategy", "metadata": {"name": "demo"}, "spec": {"environments": [environment]}}

test_promotion_without_auto_merge_rejected if {
  count(deny) == 2 with input as strategy({"branch": "environments/prod"})
}

test_auto_merge_without_checks_rejected if {
  count(deny) == 2 with input as strategy({"branch": "environments/prod", "autoMerge": true})
}

test_implicit_auto_merge_without_freeze_rejected if {
  count(deny) == 1 with input as strategy({"branch": "environments/prod", "proposedCommitStatuses": [{"key": "cluster-health"}]})
}

test_auto_merge_with_checks_allowed if {
  count(deny) == 0 with input as strategy({"branch": "environments/prod", "autoMerge": true, "proposedCommitStatuses": [{"key": "cluster-health"}, {"key": "freeze"}]})
}

test_manual_promotion_allowed if {
  count(deny) == 0 with input as strategy({"branch": "environments/prod", "autoMerge": false})
}

test_application_without_self_heal_rejected if {
  count(deny) == 1 with input as {"kind": "Application", "metadata": {"name": "demo"}, "spec": {"syncPolicy": {"automated": {}}}}
}

test_application_with_self_heal_allowed if {
  count(deny) == 0 with input as {"kind": "Application", "metadata": {"name": "demo"}, "spec": {"syncPolicy": {"automated": {"selfHeal": true}}}}
}

test_applicationset_without_self_heal_rejected if {
  count(deny) == 1 with input as {"kind": "ApplicationSet", "metadata": {"name": "apps"}, "spec": {"template": {"spec": {}}}}
}

test_homepage_tile_without_icon_rejected if {
  count(deny) == 1 with input as {"kind": "ConfigMap", "metadata": {"name": "homepage-config-v2"}, "data": {"services.yaml": "- Apps:\n    - Demo:\n        siteMonitor: https://demo.example\n", "custom.js": "const icons = {};"}}
}

test_public_parent_rejected if {
  count(deny) == 1 with input as {"kind": "HTTPRoute", "metadata": {"name": "demo", "namespace": "demo"}, "spec": {"parentRefs": [{"name": "homelab", "namespace": "envoy-gateway-system"}, {"name": "public", "namespace": "envoy-gateway-system"}]}}
}

test_ingress_rejected if {
  count(deny) == 1 with input as {"kind": "Ingress", "metadata": {"name": "demo"}}
}

test_three_replicas_without_reason_rejected if {
  count(deny) == 1 with input as {"kind": "Deployment", "metadata": {"name": "demo"}, "spec": {"replicas": 3}}
}

test_cnpg_three_instances_with_reason_allowed if {
  count(deny) == 0 with input as {"apiVersion": "postgresql.cnpg.io/v1", "kind": "Cluster", "metadata": {"name": "db", "annotations": {"homelab.wahner.dev/replicas-reason": "Quorum."}}, "spec": {"instances": 3}}
}

query_template(address) := {
  "kind": "ClusterAnalysisTemplate",
  "metadata": {"name": "probe"},
  "spec": {"metrics": [{"name": "query", "provider": {"prometheus": {"address": address}}}]},
}

test_require_query_sidecar if {
  count(deny) == 1 with input as query_template("http://prometheus:9090")
  count(deny) == 0 with input as query_template("http://127.0.0.1:18090")
  count(deny) == 1 with input as {"kind": "Deployment", "metadata": {"name": "argo-rollouts", "namespace": "argo-rollouts"}}
}
