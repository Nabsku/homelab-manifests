package rendered

import rego.v1

# Runs on rendered manifests, one document at a time. The source hydrator publishes them.
deny contains message if {
  input.kind == "Secret"
  count(object.get(input, "data", {})) + count(object.get(input, "stringData", {})) > 0
  not input.metadata.annotations["homelab.wahner.dev/public-secret-reason"]
  message := sprintf("Secret %s/%s: rendered Secrets carry no data; use an ExternalSecret or set homelab.wahner.dev/public-secret-reason", [object.get(input.metadata, "namespace", ""), input.metadata.name])
}

# GitOps Promoter merges promotion pull requests itself unless autoMerge is false.
deny contains message if {
  input.kind == "PromotionStrategy"
  some environment in input.spec.environments
  object.get(environment, "autoMerge", true) != false
  message := sprintf("PromotionStrategy %s: environment %s must set autoMerge: false; only the owner merges promotions", [input.metadata.name, environment.branch])
}
