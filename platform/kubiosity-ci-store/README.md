# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6fe67157201aad62591f8fc57cb6be04fbba4e76
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
