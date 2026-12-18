package main

import rego.v1

listing := {"path": "cluster/kustomization.yaml", "contents": {"kind": "Kustomization", "resources": ["projects/demo.yaml", "applications/demo.yaml"]}}

project := {"path": "cluster/projects/demo.yaml", "contents": {"kind": "AppProject", "metadata": {"name": "demo"}}}

application(name, project_name) := {"path": concat("", ["cluster/applications/", name, ".yaml"]), "contents": {"kind": "Application", "metadata": {"name": name}, "spec": {"project": project_name}}}

test_unlisted_application_rejected if {
  count(deny) == 1 with input as [listing, project, application("other", "demo")]
}

test_application_without_project_file_rejected if {
  count(deny) == 1 with input as [listing, project, application("demo", "missing")]
}

test_repository_secret_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo"}), {"path": "apps/demo/secret.yaml", "contents": {"apiVersion": "v1", "kind": concat("", ["Sec", "ret"]), "metadata": {"name": "repo-authored"}}}]
}

app_file(name, contents) := {"path": concat("", ["apps/", name, "/app.yaml"]), "contents": contents}

test_app_file_without_project_file_rejected if {
  count(deny) == 1 with input as [project, app_file("other", {"name": "other"})]
}

test_app_file_unknown_field_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "namespace": "other"})]
}

test_app_file_replay_modes if {
  every mode in {"local", "offsite"} {
    count(deny) == 0 with input as [project, app_file("demo", {"name": "demo", "replay": mode})]
  }
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "replay": true})]
}

test_app_file_promotion_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo", "promotion": "auto"})]
}

test_app_file_unknown_promotion_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "promotion": "always"})]
}

test_renovate_auto_rule_out_of_sync_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "promotion": "auto"}), {"path": ".github/renovate.json", "contents": {"packageRules": [{"description": "Auto-promoted Applications: demo", "matchFileNames": ["apps/other/**"]}]}}]
}

test_renovate_auto_rule_in_sync_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo", "promotion": "auto"}), {"path": ".github/renovate.json", "contents": {"packageRules": [{"description": "Auto-promoted Applications: demo", "matchFileNames": ["apps/demo/**"]}]}}]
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

test_app_file_disabling_self_heal_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "spec": {"syncPolicy": {"automated": {"selfHeal": false}}}})]
}

test_unpinned_mise_tool_rejected if {
  count(deny) == 1 with input as [{"path": "mise.toml", "contents": {"tools": {"yq": "latest"}}}]
}

test_unpinned_mise_tool_table_rejected if {
  count(deny) == 1 with input as [{"path": "mise.toml", "contents": {"tools": {"npm:renovate": {"version": "latest"}}}}]
}

test_generated_application_with_plain_source_rejected if {
  count(deny) == 1 with input as [listing, project, {"path": "cluster/applications/demo.yaml", "contents": {"kind": "Application", "metadata": {"name": "demo"}, "spec": {"project": "demo", "source": {"path": "apps/demo"}}}}]
}

test_kustomization_parent_path_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo"}), {"path": "apps/demo/kustomization.yaml", "contents": {"resources": ["../other/deployment.yaml"]}}]
}

test_prune_without_reason_rejected if {
  count(deny) == 1 with input as [project, app_file("demo", {"name": "demo", "spec": {"syncPolicy": {"automated": {"prune": true}}}})]
}

test_prune_with_reason_allowed if {
  count(deny) == 0 with input as [project, app_file("demo", {"name": "demo", "metadata": {"annotations": {"homelab.wahner.dev/prune-reason": "Removes stale generated ConfigMaps."}}, "spec": {"syncPolicy": {"automated": {"prune": true}}}})]
}

