# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 04cc807cae5dcb25c7767e5e883e4a355df91257
kustomize build ./platform/cloudnative-pg --enable-helm
```
