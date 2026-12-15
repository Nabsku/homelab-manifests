# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9c93b82295d5036b414f8049c6694ef4be6c4077
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
