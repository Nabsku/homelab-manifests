package main

import rego.v1

listing := {"path": "cluster/kustomization.yaml", "contents": {"kind": "Kustomization", "resources": ["projects/demo.yaml", "applications/demo.yaml"]}}

project := {"path": "cluster/projects/demo.yaml", "contents": {"kind": "AppProject", "metadata": {"name": "demo"}}}

application(name, project_name) := {"path": concat("", ["cluster/applications/", name, ".yaml"]), "contents": {"kind": "Application", "metadata": {"name": name}, "spec": {"project": project_name}}}

test_listed_application_with_project_allowed if {
  count(deny) == 0 with input as [listing, project, application("demo", "demo")]
}

test_unlisted_application_rejected if {
  count(deny) == 1 with input as [listing, project, application("other", "demo")]
}

test_application_without_project_file_rejected if {
  count(deny) == 1 with input as [listing, project, application("demo", "missing")]
}

test_repository_secret_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo"}), {"path": "apps/demo/secret.yaml", "contents": {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "repo-authored"}}}]
}

test_external_secret_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo"}), {"path": "apps/demo/external-secret.yaml", "contents": {"apiVersion": "external-secrets.io/v1", "kind": "ExternalSecret", "metadata": {"name": "from-store"}}}]
}

app_file(name, contents) := {"path": concat("", ["apps/", name, "/app.yaml"]), "contents": contents}

test_app_file_with_project_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo", "spec": {"destination": {"namespace": "other"}}})]
}

test_app_file_without_project_file_rejected if {
  count(deny) == 1 with input as [project, app_file("other", {"name": "other"})]
}

test_app_file_unknown_field_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "namespace": "other"})]
}

test_app_file_project_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "spec": {"project": "default"}})]
}

test_app_file_and_application_with_same_name_rejected if {
  count(deny) == 1 with input as [listing, project, application("demo", "demo"), app_file("demo", {"name": "demo"})]
}

test_undeployed_directory_rejected if {
  count(deny) == 1 with input as [{"path": "apps/demo/deployment.yaml", "contents": {"kind": "Deployment"}}]
}

test_directory_with_app_file_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo"}), {"path": "apps/demo/deployment.yaml", "contents": {"kind": "Deployment"}}]
}
