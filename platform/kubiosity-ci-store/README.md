# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e10c17491ad02673d83f389718bd2e64ae5f0c1c
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
