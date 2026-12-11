# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dabce98acd75e0edf292ad91a6accbf2fe4fa264
kustomize build ./platform/tailscale-operator --enable-helm
```
