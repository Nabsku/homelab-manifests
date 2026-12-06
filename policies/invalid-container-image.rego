package main

import rego.v1

deny contains message if {
  walk(input, [path, image])
  is_string(image)
  count(path) >= 3
  path[count(path) - 1] == "image"
  path[count(path) - 3] in {"containers", "initContainers", "ephemeralContainers"}
  count(split(image, "@")) > 2
  message := sprintf("container image at %v has multiple @ separators; retain only one digest", [path])
}
