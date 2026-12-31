# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 13df4699a77380515d8d945b70136884d51d18d9
kustomize build ./platform/blackbox-exporter --enable-helm
```
