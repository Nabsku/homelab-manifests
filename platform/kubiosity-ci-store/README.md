# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout eb70114c6d1373b9f14bec33be79451305e42179
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
