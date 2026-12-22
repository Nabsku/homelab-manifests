package projects

import rego.v1

repo := "https://github.com/Nabsku/homelab-manifests.git"

app_file(name, extra) := {
  "path": sprintf("apps/%s/app.yaml", [name]),
  "contents": object.union({"name": name}, extra),
}

project(name, spec) := {
  "path": sprintf("cluster/projects/%s.yaml", [name]),
  "contents": {"kind": "AppProject", "metadata": {"name": name}, "spec": spec},
}

rendered(dir_name, obj) := {
  "path": sprintf(".cache/rendered/%s.yaml", [dir_name]),
  "contents": obj,
}

base_spec := {
  "sourceRepos": [repo],
  "destinations": [{"server": "https://kubernetes.default.svc", "namespace": "demo"}],
  "namespaceResourceWhitelist": [{"group": "apps", "kind": "Deployment"}],
}

deployment := {
  "apiVersion": "apps/v1",
  "kind": "Deployment",
  "metadata": {"name": "demo", "namespace": "demo"},
}

test_matching_project_allowed if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", deployment),
  ]
}

test_cluster_only_project_with_namespace_blacklist_allowed if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", {
      "sourceRepos": [repo],
      "destinations": [{"server": "https://kubernetes.default.svc", "namespace": "demo"}],
      "clusterResourceWhitelist": [{"group": "storage.k8s.io", "kind": "StorageClass", "name": "fast"}],
      "namespaceResourceBlacklist": [{"group": "*", "kind": "*"}],
    }),
    rendered("apps-demo", {"apiVersion": "storage.k8s.io/v1", "kind": "StorageClass", "metadata": {"name": "fast"}}),
  ]
}

test_omitted_namespace_whitelist_and_blacklist_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", {
      "sourceRepos": [repo],
      "destinations": [{"server": "https://kubernetes.default.svc", "namespace": "demo"}],
      "clusterResourceWhitelist": [{"group": "storage.k8s.io", "kind": "StorageClass", "name": "fast"}],
    }),
    rendered("apps-demo", {"apiVersion": "storage.k8s.io/v1", "kind": "StorageClass", "metadata": {"name": "fast"}}),
  ]
}

test_missing_namespace_kind_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "v1", "kind": "Service", "metadata": {"name": "demo", "namespace": "demo"}}),
  ]
}

test_missing_cluster_kind_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "storage.k8s.io/v1", "kind": "StorageClass", "metadata": {"name": "fast"}}),
  ]
}

test_missing_destination_namespace_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {
      "namespaceResourceWhitelist": [
        {"group": "apps", "kind": "Deployment"},
        {"group": "gateway.networking.k8s.io", "kind": "ReferenceGrant"},
      ],
    })),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "gateway.networking.k8s.io/v1beta1", "kind": "ReferenceGrant", "metadata": {"name": "gw", "namespace": "envoy-gateway-system"}}),
  ]
}

test_unused_namespace_kind_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {
      "namespaceResourceWhitelist": [
        {"group": "apps", "kind": "Deployment"},
        {"group": "", "kind": "ConfigMap"},
      ],
    })),
    rendered("apps-demo", deployment),
  ]
}

test_unused_cluster_kind_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {
      "clusterResourceWhitelist": [{"group": "storage.k8s.io", "kind": "StorageClass", "name": "stale"}],
    })),
    rendered("apps-demo", deployment),
  ]
}

test_unused_destination_namespace_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {
      "destinations": [
        {"server": "https://kubernetes.default.svc", "namespace": "demo"},
        {"server": "https://kubernetes.default.svc", "namespace": "stale"},
      ],
    })),
    rendered("apps-demo", deployment),
  ]
}

test_helm_test_hook_ignored if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "v1", "kind": "Pod", "metadata": {"name": "demo-test", "annotations": {"helm.sh/hook": "test"}}}),
  ]
}

test_unused_source_repo_rejected if {
  count(deny) == 1 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {"sourceRepos": [repo, "https://example.com/other.git"]})),
    rendered("apps-demo", deployment),
  ]
}

test_plain_application_checked if {
  count(deny) == 0 with input as [
    {
      "path": "cluster/applications/argocd.yaml",
      "contents": {
        "kind": "Application",
        "metadata": {"name": "argocd"},
        "spec": {
          "project": "argocd",
          "source": {"repoURL": repo, "path": "platform/argocd"},
          "destination": {"namespace": "argocd"},
        },
      },
    },
    project("argocd", {
      "sourceRepos": [repo],
      "destinations": [{"server": "https://kubernetes.default.svc", "namespace": "argocd"}],
      "namespaceResourceWhitelist": [{"group": "apps", "kind": "Deployment"}],
    }),
    rendered("platform-argocd", {"apiVersion": "apps/v1", "kind": "Deployment", "metadata": {"name": "server", "namespace": "argocd"}}),
  ]
}

test_cluster_kind_in_namespace_whitelist_rejected if {
  some message in deny with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {"namespaceResourceWhitelist": [
      {"group": "apps", "kind": "Deployment"},
      {"group": "rbac.authorization.k8s.io", "kind": "ClusterRole"},
    ]})),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "rbac.authorization.k8s.io/v1", "kind": "ClusterRole", "metadata": {"name": "demo"}}),
  ]
  contains(message, "rendered cluster-scoped rbac.authorization.k8s.io/ClusterRole demo is not permitted")
}

test_namespaced_object_without_namespace_uses_namespace_whitelist if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", {"apiVersion": "apps/v1", "kind": "Deployment", "metadata": {"name": "demo"}}),
  ]
}

test_rendered_crd_scope_used if {
  crd := {"apiVersion": "apiextensions.k8s.io/v1", "kind": "CustomResourceDefinition", "metadata": {"name": "widgets.example.com"}, "spec": {"group": "example.com", "names": {"kind": "Widget"}, "scope": "Cluster"}}
  some message in deny with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {"namespaceResourceWhitelist": [
      {"group": "apps", "kind": "Deployment"},
      {"group": "example.com", "kind": "Widget"},
    ]})),
    rendered("apps-demo", deployment),
    rendered("platform-widgets", crd),
    rendered("apps-demo", {"apiVersion": "example.com/v1", "kind": "Widget", "metadata": {"name": "demo"}}),
  ]
  contains(message, "rendered cluster-scoped example.com/Widget demo is not permitted")
}

test_unknown_scope_rejected if {
  some message in deny with input as [
    app_file("demo", {}),
    project("demo", base_spec),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "example.com/v1", "kind": "Widget", "metadata": {"name": "demo"}}),
  ]
  contains(message, "cannot tell whether rendered example.com/Widget demo is cluster-scoped")
}

test_external_crd_scope_used if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {"clusterResourceWhitelist": [{"group": "cilium.io", "kind": "CiliumClusterwideNetworkPolicy"}]})),
    rendered("apps-demo", deployment),
    rendered("apps-demo", {"apiVersion": "cilium.io/v2", "kind": "CiliumClusterwideNetworkPolicy", "metadata": {"name": "demo"}}),
  ]
}

test_glob_entries_match if {
  count(deny) == 0 with input as [
    app_file("demo", {}),
    project("demo", object.union(base_spec, {"namespaceResourceWhitelist": [{"group": "*.example.com", "kind": "Gadget*"}]})),
    rendered("apps-demo", {"apiVersion": "api.example.com/v1", "kind": "GadgetPool", "metadata": {"name": "demo", "namespace": "demo"}}),
  ]
}

test_cronjob_action_job_requires_selected_project_and_cronjob if {
  job := {"group": "batch", "kind": "Job"}
  cron := {"apiVersion": "batch/v1", "kind": "CronJob"}
  docs := [app_file("descheduler", {}), rendered("apps-descheduler", cron), app_file("demo", {}), rendered("apps-demo", cron)]
  any_namespace_match("descheduler", job) with input as docs
  not any_namespace_match("demo", job) with input as docs
  not any_namespace_match("descheduler", job) with input as [app_file("descheduler", {})]
  not any_namespace_match("descheduler", {"group": "batch", "kind": "*"}) with input as docs
}
