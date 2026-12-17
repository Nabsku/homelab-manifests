# Read rendered resources, not names or selectors supplied by the descriptor.
def named:
  if type == "string" and test("^[a-z0-9][a-z0-9.-]*$") then .
  else error("Expected a named Rollout, Deployment or Service") end;

[.[] | select(.apiVersion == "argoproj.io/v1alpha1" and .kind == "Rollout") |
  if (.metadata.namespace // $namespace) != $namespace or
     .spec.workloadRef.apiVersion != "apps/v1" or .spec.workloadRef.kind != "Deployment" or
     .spec.strategy.blueGreen == null then
    error("Replay supports blue-green Deployment workloadRefs in the application namespace")
  else {
    name: (.metadata.name | named),
    deployment: (.spec.workloadRef.name | named),
    active: (.spec.strategy.blueGreen.activeService | named),
    preview: (.spec.strategy.blueGreen.previewService | named)
  } end
] as $rollouts |
(if $rollouts == [] then {} else {
  # Selection allows only the trusted sync options plus RespectIgnoreDifferences.
  syncPolicy: {syncOptions: ([ $app.spec.syncPolicy.syncOptions[]? | select(. == "ServerSideApply=true") ] +
    ["RespectIgnoreDifferences=true"])},
  ignoreDifferences: [$rollouts[] |
    {group:"apps", kind:"Deployment", name:.deployment, jsonPointers:["/spec/replicas"]},
    {group:"", kind:"Service", name:(.active, .preview), jsonPointers:["/spec/selector/rollouts-pod-template-hash"]}
  ]
} end) as $expected |
def normalize:
  if has("ignoreDifferences") then .ignoreDifferences |= sort | .syncPolicy.syncOptions |= sort else . end;
($app.spec // {} | del(.destination)) as $overrides |
if ($overrides | normalize) != ($expected | normalize)
then error("Application overrides must match the rendered Rollout workloadRefs and Services")
else {$namespace, rollouts: [$rollouts[].name], $overrides} end
