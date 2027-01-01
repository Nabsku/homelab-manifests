# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cd088ceaafbc79f34cb0118845c3835d564a58d2
kustomize build ./platform/external-secrets-config --enable-helm
```
