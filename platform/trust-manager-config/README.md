# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e1d558d7f49bbde6332f06162f4ec334cc8826b6
kustomize build ./platform/trust-manager-config --enable-helm
```
