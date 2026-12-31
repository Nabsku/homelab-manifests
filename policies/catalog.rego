package catalog

import rego.v1

# Runs with --combine on the rendered apps/ manifests: every route people open has a Homepage tile.

url_host(url) := match[1] if match := regex.find_all_string_submatch_n(`^https?://([^/:]+)`, url, 1)[0]

homepage_hosts contains host if {
  some document in input
  document.contents.kind == "ConfigMap"
  document.contents.metadata.name == "homepage-config-v2"
  services := yaml.unmarshal(document.contents.data["services.yaml"])
  some group in services
  some _, entries in group
  some entry in entries
  some _, tile in entry
  some url in [object.get(tile, "href", ""), object.get(tile, "siteMonitor", "")]
  host := url_host(url)
}

deny contains message if {
  some document in input
  startswith(document.path, ".cache/rendered/apps-")
  route := document.contents
  route.kind == "HTTPRoute"
  not route.metadata.annotations["homelab.wahner.dev/no-homepage-reason"]
  some host in route.spec.hostnames
  not host in homepage_hosts
  message := sprintf("HTTPRoute %s: %s has no tile in apps/homepage/values.yaml; add one or set homelab.wahner.dev/no-homepage-reason", [route.metadata.name, host])
}
