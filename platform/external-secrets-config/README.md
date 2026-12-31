# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3c05a3e15745c6a7d10c6c0c2213ea7e57858f78
kustomize build ./platform/external-secrets-config --enable-helm
```
