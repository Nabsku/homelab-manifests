# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 60f10dc669870fde180b26967b60016da28f6ce0
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
