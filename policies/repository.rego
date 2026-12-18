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

# The ApplicationSets in cluster/applicationsets/ generate one Application from each app.yaml.
app_files contains document if {
  some document in input
  regex.match(`^(apps|platform)/[^/]+/app\.yaml$`, document.path)
}

deny contains message if {
  some document in app_files
  not is_string(document.contents.name)
  message := sprintf("%s: name must be a string", [document.path])
}

deny contains message if {
  some document in app_files
  some key in object.keys(document.contents)
  not key in {"name", "promotion", "replay", "metadata", "spec"}
  message := sprintf("%s: unknown app.yaml field %q", [document.path, key])
}

deny contains message if {
  some document in app_files
  replay := document.contents.replay
  not replay in {"local", "offsite"}
  message := sprintf("%s: replay must be local or offsite, not %v", [document.path, replay])
}

deny contains message if {
  some document in app_files
  promotion := document.contents.promotion
  not promotion in {"auto", "manual"}
  message := sprintf("%s: promotion must be auto or manual, not %v", [document.path, promotion])
}

# Renovate rules for auto-promoted Applications list exactly the app.yaml directories with promotion: auto.
auto_promoted_directories contains regex.replace(document.path, `/app\.yaml$`, "") if {
  some document in app_files
  document.contents.promotion == "auto"
}

deny contains message if {
  some document in input
  document.path == ".github/renovate.json"
  some rule in document.contents.packageRules
  regex.match(`[Aa]uto-promoted Application`, object.get(rule, "description", ""))
  listed := {trim_suffix(pattern, "/**") | some pattern in rule.matchFileNames}
  listed != auto_promoted_directories
  message := sprintf(".github/renovate.json: rule %q must match exactly the promotion: auto directories; missing %v, extra %v", [rule.description, auto_promoted_directories - listed, listed - auto_promoted_directories])
}

# The ApplicationSet controller ignores a patched project.
deny contains message if {
  some document in app_files
  document.contents.spec.project
  message := sprintf("%s: spec.project is always the Application name", [document.path])
}

deny contains message if {
  some document in app_files
  automated := document.contents.spec.syncPolicy.automated
  object.get(automated, "selfHeal", true) != true
  message := sprintf("%s: spec.syncPolicy.automated.selfHeal must remain true", [document.path])
}

deny contains message if {
  some document in input
  document.path == "mise.toml"
  some tool, version in document.contents.tools
  not regex.match(`^[0-9]+\.[0-9]+\.[0-9]+$`, tool_version(version))
  message := sprintf("mise.toml: tool %q version %q must be pinned to an exact x.y.z version", [tool, version])
}

# A tool is either a version string or a table with a version key.
tool_version(version) := version if is_string(version)

tool_version(tool) := object.get(tool, "version", "") if is_object(tool)

deny contains message if {
  some document in app_files
  not document.contents.name in project_names
  message := sprintf("%s: AppProject %q has no file in cluster/projects/", [document.path, document.contents.name])
}

application_names contains document.contents.name if some document in app_files

deny contains message if {
  some document in applications
  document.contents.metadata.name in application_names
  message := sprintf("%s: Application %q is also generated from an app.yaml", [document.path, document.contents.metadata.name])
}

deny contains message if {
  some document in app_files
  some other in app_files
  document.path < other.path
  document.contents.name == other.contents.name
  message := sprintf("%s: Application name %q is also used by %s", [document.path, document.contents.name, other.path])
}

deployed_directories contains regex.replace(document.path, `/app\.yaml$`, "") if some document in app_files

deployed_directories contains document.contents.spec.source.path if some document in applications

deployed_directories contains document.contents.spec.sourceHydrator.drySource.path if some document in applications

workload_directories contains concat("/", array.slice(parts, 0, 2)) if {
  some document in input
  parts := split(document.path, "/")
  parts[0] in {"apps", "platform"}
  count(parts) > 2
}

deny contains message if {
  some directory in workload_directories
  not directory in deployed_directories
  message := sprintf("%s: no app.yaml or Application deploys this directory", [directory])
}

# Every other Application is generated from an app.yaml and hydrated.
plain_applications := {"argocd", "homelab-root"}

deny contains message if {
  some document in input
  startswith(document.path, "cluster/")
  document.contents.kind == "Application"
  document.contents.spec.source
  not document.contents.metadata.name in plain_applications
  message := sprintf("%s: only argocd and homelab-root use spec.source; generate the Application from an app.yaml", [document.path])
}

# Argo CD hydrates an Application only for commits that change its own directory.
kustomization_paths(contents) := array.concat(
  array.concat(object.get(contents, "resources", []), object.get(contents, "components", [])),
  [patch.path | some patch in object.get(contents, "patches", []); patch.path],
)

deny contains message if {
  some document in input
  endswith(document.path, "kustomization.yaml")
  some path in kustomization_paths(document.contents)
  is_string(path)
  regex.match(`(^|/)\.\.(/|$)`, path)
  message := sprintf("%s: %q leaves the Application directory; keep everything an Application renders inside it", [document.path, path])
}

deny contains message if {
  some document in app_files
  document.contents.spec.syncPolicy.automated.prune == true
  not document.contents.metadata.annotations["homelab.wahner.dev/prune-reason"]
  message := sprintf("%s: automated pruning needs metadata.annotations homelab.wahner.dev/prune-reason", [document.path])
}
