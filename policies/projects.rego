package projects

import rego.v1

# Runs with --combine on AppProjects, Applications/app.yaml files, and rendered manifests.
# Verifies each AppProject permits exactly the destinations and resource kinds its Application renders.

projects[name] := document.contents if {
  some document in input
  startswith(document.path, "cluster/projects/")
  document.contents.kind == "AppProject"
  name := document.contents.metadata.name
}

apps[name] := {
  "project": object.get(spec, "project", name),
  "namespace": namespace,
  "repo_url": "https://github.com/Nabsku/homelab-manifests.git",
  "rendered_path": sprintf(".cache/rendered/%s.yaml", [replace(directory, "/", "-")]),
} if {
  some document in input
  regex.match(`^(apps|platform)/[^/]+/app\.yaml$`, document.path)
  name := document.contents.name
  directory := regex.replace(document.path, `/app\.yaml$`, "")
  spec := object.get(document.contents, "spec", {})
  destination := object.get(spec, "destination", {})
  namespace := object.get(destination, "namespace", name)
}

apps[name] := {
  "project": document.contents.spec.project,
  "namespace": document.contents.spec.destination.namespace,
  "repo_url": application_repo_url(document.contents.spec),
  "rendered_path": sprintf(".cache/rendered/%s.yaml", [replace(directory, "/", "-")]),
} if {
  some document in input
  startswith(document.path, "cluster/applications/")
  document.contents.kind == "Application"
  name := document.contents.metadata.name
  directory := application_source_path(document.contents.spec)
}

application_source_path(spec) := spec.source.path

application_source_path(spec) := spec.sourceHydrator.drySource.path

application_repo_url(spec) := spec.source.repoURL

application_repo_url(spec) := spec.sourceHydrator.drySource.repoURL

project_by_rendered_path[app.rendered_path] := app.project if {
  some app in apps
}

project_app_namespaces[app.project] contains app.namespace if {
  some app in apps
}

needed_source_repos[app.project] contains app.repo_url if {
  some app in apps
}

project_source_repos[name] contains repo if {
  some name, project in projects
  some repo in object.get(project.spec, "sourceRepos", [])
}

rendered_by_project[project_name] contains document.contents if {
  some document in input
  project_name := project_by_rendered_path[document.path]
  document.contents.kind
  not helm_test_hook(document.contents)
}

# Argo CD ignores Helm test hooks during sync.
helm_test_hook(obj) if {
  hook := obj.metadata.annotations["helm.sh/hook"]
  some part in split(hook, ",")
  trim_space(part) in {"test", "test-success", "test-failure"}
}

api_group(obj) := split(obj.apiVersion, "/")[0] if contains(obj.apiVersion, "/")

api_group(obj) := "" if not contains(obj.apiVersion, "/")

has_namespace(obj) if {
  ns := obj.metadata.namespace
  ns != ""
}

# Argo CD checks cluster-scoped kinds only against clusterResourceWhitelist, so each rendered
# object needs a known scope. Built-in groups are listed here; custom kinds take the scope of
# their rendered CustomResourceDefinition or of external_crd_scopes.
builtin_groups := {
  "", "admissionregistration.k8s.io", "apiextensions.k8s.io", "apiregistration.k8s.io", "apps",
  "autoscaling", "batch", "certificates.k8s.io", "coordination.k8s.io", "discovery.k8s.io",
  "events.k8s.io", "flowcontrol.apiserver.k8s.io", "networking.k8s.io", "node.k8s.io", "policy",
  "rbac.authorization.k8s.io", "resource.k8s.io", "scheduling.k8s.io", "storage.k8s.io",
}

# Every other built-in kind is namespaced.
builtin_cluster_kinds := {
  ["", "Namespace"], ["", "Node"], ["", "PersistentVolume"],
  ["admissionregistration.k8s.io", "MutatingAdmissionPolicy"],
  ["admissionregistration.k8s.io", "MutatingAdmissionPolicyBinding"],
  ["admissionregistration.k8s.io", "MutatingWebhookConfiguration"],
  ["admissionregistration.k8s.io", "ValidatingAdmissionPolicy"],
  ["admissionregistration.k8s.io", "ValidatingAdmissionPolicyBinding"],
  ["admissionregistration.k8s.io", "ValidatingWebhookConfiguration"],
  ["apiextensions.k8s.io", "CustomResourceDefinition"],
  ["apiregistration.k8s.io", "APIService"],
  ["certificates.k8s.io", "CertificateSigningRequest"], ["certificates.k8s.io", "ClusterTrustBundle"],
  ["flowcontrol.apiserver.k8s.io", "FlowSchema"], ["flowcontrol.apiserver.k8s.io", "PriorityLevelConfiguration"],
  ["networking.k8s.io", "IngressClass"], ["networking.k8s.io", "IPAddress"], ["networking.k8s.io", "ServiceCIDR"],
  ["node.k8s.io", "RuntimeClass"],
  ["rbac.authorization.k8s.io", "ClusterRole"], ["rbac.authorization.k8s.io", "ClusterRoleBinding"],
  ["resource.k8s.io", "DeviceClass"], ["resource.k8s.io", "ResourceSlice"],
  ["scheduling.k8s.io", "PriorityClass"],
  ["storage.k8s.io", "CSIDriver"], ["storage.k8s.io", "CSINode"], ["storage.k8s.io", "StorageClass"],
  ["storage.k8s.io", "VolumeAttachment"], ["storage.k8s.io", "VolumeAttributesClass"],
}

# CRDs installed outside the rendered manifests; Cilium's operator installs its own CRDs.
external_crd_scopes := {
  ["cilium.io", "CiliumClusterwideNetworkPolicy"]: "Cluster",
  ["cilium.io", "CiliumL2AnnouncementPolicy"]: "Cluster",
  ["cilium.io", "CiliumLoadBalancerIPPool"]: "Cluster",
  ["cilium.io", "CiliumNetworkPolicy"]: "Namespaced",
}

rendered_crd_scopes[[crd.spec.group, crd.spec.names.kind]] := crd.spec.scope if {
  some document in input
  crd := document.contents
  crd.kind == "CustomResourceDefinition"
}

known_scope(obj) := "Cluster" if [api_group(obj), obj.kind] in builtin_cluster_kinds

known_scope(obj) := "Namespaced" if {
  api_group(obj) in builtin_groups
  not [api_group(obj), obj.kind] in builtin_cluster_kinds
}

known_scope(obj) := rendered_crd_scopes[[api_group(obj), obj.kind]] if not api_group(obj) in builtin_groups

known_scope(obj) := external_crd_scopes[[api_group(obj), obj.kind]] if {
  not api_group(obj) in builtin_groups
  not rendered_crd_scopes[[api_group(obj), obj.kind]]
}

scope(obj) := known_scope(obj)

# An unknown kind with a namespace can only be namespaced.
scope(obj) := "Namespaced" if {
  not known_scope(obj)
  has_namespace(obj)
}

denies_all_namespaced(project) if {
  some entry in object.get(project.spec, "namespaceResourceBlacklist", [])
  entry.group == "*"
  entry.kind == "*"
}

cluster_entry_matches(entry, obj) if {
  scope(obj) == "Cluster"
  entry_field_matches(entry.group, api_group(obj))
  entry_field_matches(entry.kind, obj.kind)
  entry_field_matches(object.get(entry, "name", "*"), obj.metadata.name)
}

namespace_entry_matches(entry, obj) if {
  scope(obj) == "Namespaced"
  entry_field_matches(entry.group, api_group(obj))
  entry_field_matches(entry.kind, obj.kind)
}

# Argo CD matches group, kind and name as globs without separators.
entry_field_matches(pattern, actual) if glob.match(pattern, null, actual)

cluster_allowed(project, obj) if {
  some entry in object.get(project.spec, "clusterResourceWhitelist", [])
  cluster_entry_matches(entry, obj)
}

namespace_allowed(project, obj) if {
  not denies_all_namespaced(project)
  some entry in object.get(project.spec, "namespaceResourceWhitelist", [])
  namespace_entry_matches(entry, obj)
}

destination_namespaces[name] contains dest.namespace if {
  some name, project in projects
  some dest in object.get(project.spec, "destinations", [])
}

needed_namespaces[project_name] contains ns if {
  some project_name, namespaces in project_app_namespaces
  some ns in namespaces
}

needed_namespaces[project_name] contains obj.metadata.namespace if {
  some project_name, objects in rendered_by_project
  some obj in objects
  scope(obj) == "Namespaced"
  has_namespace(obj)
}

format_gk(group, kind) := kind if group == ""

format_gk(group, kind) := sprintf("%s/%s", [group, kind]) if group != ""

format_object_name(obj) := sprintf("%s/%s", [obj.metadata.namespace, obj.metadata.name]) if has_namespace(obj)

format_object_name(obj) := obj.metadata.name if not has_namespace(obj)

format_cluster_entry(entry) := sprintf("%s (%s)", [format_gk(entry.group, entry.kind), entry.name]) if entry.name

format_cluster_entry(entry) := format_gk(entry.group, entry.kind) if not entry.name

# In Argo CD, omitting namespaceResourceWhitelist allows every namespaced kind.
deny contains message if {
  some name, project in projects
  count(object.get(project.spec, "namespaceResourceWhitelist", [])) == 0
  not denies_all_namespaced(project)
  message := sprintf("AppProject %s: set namespaceResourceWhitelist or deny all namespaced resources with namespaceResourceBlacklist", [name])
}

deny contains message if {
  some name, project in projects
  some obj in rendered_by_project[name]
  scope(obj) == "Namespaced"
  not namespace_allowed(project, obj)
  message := sprintf("AppProject %s: rendered %s %s is not permitted by namespaceResourceWhitelist", [name, format_gk(api_group(obj), obj.kind), format_object_name(obj)])
}

deny contains message if {
  some name, project in projects
  some obj in rendered_by_project[name]
  scope(obj) == "Cluster"
  not cluster_allowed(project, obj)
  message := sprintf("AppProject %s: rendered cluster-scoped %s %s is not permitted by clusterResourceWhitelist", [name, format_gk(api_group(obj), obj.kind), obj.metadata.name])
}

deny contains message if {
  some name, _ in projects
  some obj in rendered_by_project[name]
  not scope(obj)
  message := sprintf("AppProject %s: cannot tell whether rendered %s %s is cluster-scoped; no CustomResourceDefinition is rendered for it, so add its scope to external_crd_scopes in policies/projects.rego", [name, format_gk(api_group(obj), obj.kind), obj.metadata.name])
}

deny contains message if {
  some name, _ in projects
  some ns in needed_namespaces[name]
  not ns in object.get(destination_namespaces, name, set())
  message := sprintf("AppProject %s: destination namespace %q is required but missing from spec.destinations", [name, ns])
}

deny contains message if {
  some name, project in projects
  some entry in object.get(project.spec, "clusterResourceWhitelist", [])
  not any_cluster_match(name, entry)
  message := sprintf("AppProject %s: unused clusterResourceWhitelist entry %s", [name, format_cluster_entry(entry)])
}

any_cluster_match(project_name, entry) if {
  some obj in rendered_by_project[project_name]
  cluster_entry_matches(entry, obj)
}

deny contains message if {
  some name, project in projects
  some entry in object.get(project.spec, "namespaceResourceWhitelist", [])
  not any_namespace_match(name, entry)
  message := sprintf("AppProject %s: unused namespaceResourceWhitelist entry %s", [name, format_gk(entry.group, entry.kind)])
}

any_namespace_match(project_name, entry) if {
  project_name in {"descheduler", "recyclarr", "wanderer"}
  entry == {"group": "batch", "kind": "Job"}
  some obj in rendered_by_project[project_name]
  obj.apiVersion == "batch/v1"
  obj.kind == "CronJob"
}

any_namespace_match(project_name, entry) if {
  some obj in rendered_by_project[project_name]
  namespace_entry_matches(entry, obj)
}

deny contains message if {
  some name, _ in projects
  some ns in destination_namespaces[name]
  not ns in object.get(needed_namespaces, name, set())
  message := sprintf("AppProject %s: unused destination namespace %q", [name, ns])
}

deny contains message if {
  some name, _ in projects
  some repo in object.get(needed_source_repos, name, set())
  not repo in object.get(project_source_repos, name, set())
  message := sprintf("AppProject %s: source repo %q is required but missing from spec.sourceRepos", [name, repo])
}

deny contains message if {
  some name, _ in projects
  some repo in object.get(project_source_repos, name, set())
  not repo in object.get(needed_source_repos, name, set())
  message := sprintf("AppProject %s: unused source repo %q", [name, repo])
}
