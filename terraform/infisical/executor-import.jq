# Bind the state-only import to the reviewed folder. No preview actions are applied.
[.resource_changes[] | select(.change.importing or .previous_address or .change.actions != ["no-op"])]
| if length == 1 and (.[0] |
    .address == $folder and .previous_address == null and
    (.change.actions == ["no-op"] or .change.actions == ["update"]) and
    .change.importing.id == .change.before.id and
    (.change.before.id | type == "string" and length > 0) and
    .change.before.project_id == env.TF_VAR_project_id and
    .change.before.environment_slug == "prod" and
    .change.before.path == "/kubernetes/Executor" and
    .change.after.force_delete == false and
    ((.change.before | del(.force_delete, .environment_id, .path)) ==
     (.change.after | del(.force_delete, .environment_id, .path)))
  ) then {commit: env.GITHUB_SHA, changes: .}
  else error("Expected only the Executor folder import and its provider defaults")
  end
