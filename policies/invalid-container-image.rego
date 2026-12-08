package main

import rego.v1

deny contains message if {
  walk(input, [path, image])
  is_string(image)
  count(path) >= 3
  path[count(path) - 1] == "image"
  path[count(path) - 3] in {"containers", "initContainers", "ephemeralContainers"}
  not pinned(image)
  message := sprintf("container image %q at %v must be repository:tag@sha256:<digest>", [image, path])
}

deny contains message if {
  input.apiVersion == "postgresql.cnpg.io/v1"
  input.kind == "Cluster"
  image := input.spec.imageName
  not pinned(image)
  message := sprintf("CloudNativePG imageName %q must be repository:tag@sha256:<digest>", [image])
}

pinned(image) if {
  parts := split(image, "@")
  count(parts) == 2
  regex.match(`^sha256:[a-f0-9]{64}$`, parts[1])
  segments := split(parts[0], "/")
  regex.match(`^[^:]+:[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$`, segments[count(segments) - 1])
}
