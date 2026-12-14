# A plan can preview deletes. Applying one requires both the digest and confirmation.
.resource_changes
| if type != "array" then error("Missing resource changes")
  elif any(.[]; .change.importing or .previous_address) then
    if any(.[]; .change.actions != ["no-op"]) then
      error("State migration must not change live resources")
    else . end
  elif any(.[]; .change.actions | IN(["no-op"], ["create"], ["update"], ["delete"], ["delete","create"], ["create","delete"]) | not) then
    error("Unsupported resource action")
  elif env.APPROVED_PLAN != "" and env.APPROVE_DESTROY != "true" and any(.[]; .change.actions | index("delete")) then
    error("Confirm deletes and replacements before applying this plan")
  else . end
| {commit: env.GITHUB_SHA, changes: sort_by(.address)}
