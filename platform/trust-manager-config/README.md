# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d94a496b739abfccd4e579d49cdb660f0ecae69e
kustomize build ./platform/trust-manager-config --enable-helm
```
