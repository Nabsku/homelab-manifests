# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 02f108285f3393a767004a6ff1b669e045e6c55d
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
