# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2105331f069854552be2913f2bf92e1445b2aa50
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
