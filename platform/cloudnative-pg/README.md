# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1961ac0c80be3a6b0b6004fa568435412b8690c5
kustomize build ./platform/cloudnative-pg --enable-helm
```
