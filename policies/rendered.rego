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

# Every Application enables automated sync with selfHeal.
deny contains message if {
  input.kind == "Application"
  object.get(object.get(object.get(input.spec, "syncPolicy", {}), "automated", {}), "selfHeal", false) != true
  message := sprintf("Application %s: spec.syncPolicy.automated.selfHeal must be true", [input.metadata.name])
}

deny contains message if {
  input.kind == "ApplicationSet"
  object.get(object.get(object.get(input.spec.template.spec, "syncPolicy", {}), "automated", {}), "selfHeal", false) != true
  message := sprintf("ApplicationSet %s: spec.template.spec.syncPolicy.automated.selfHeal must be true", [input.metadata.name])
}

# Every Homepage tile with siteMonitor needs a matching icon entry in custom.js.
deny contains message if {
  input.kind == "ConfigMap"
  input.metadata.name == "homepage-config"
  services := yaml.unmarshal(input.data["services.yaml"])
  custom_js := object.get(input.data, "custom.js", "")
  some group in services
  some _, entries in group
  some entry in entries
  some name, cfg in entry
  cfg.siteMonitor
  not contains(custom_js, sprintf("%q:", [name]))
  message := sprintf("ConfigMap homepage-config: service %q sets siteMonitor but has no icon entry in custom.js", [name])
}
