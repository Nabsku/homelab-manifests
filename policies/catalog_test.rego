package catalog

import rego.v1

homepage := {"path": ".cache/rendered/apps-homepage.yaml", "contents": {"kind": "ConfigMap", "metadata": {"name": "homepage-config-v2"}, "data": {"services.yaml": "- Apps:\n    - Demo:\n        href: https://demo.example\n"}}}

route(host, annotations) := {"path": ".cache/rendered/apps-demo.yaml", "contents": {"kind": "HTTPRoute", "metadata": {"name": "demo", "annotations": annotations}, "spec": {"hostnames": [host]}}}

test_route_with_tile_allowed if {
  count(deny) == 0 with input as [homepage, route("demo.example", {})]
}

test_route_without_tile_rejected if {
  count(deny) == 1 with input as [homepage, route("other.example", {})]
}

test_exempt_route_allowed if {
  count(deny) == 0 with input as [homepage, route("other.example", {"homelab.wahner.dev/no-homepage-reason": "API backend."})]
}
