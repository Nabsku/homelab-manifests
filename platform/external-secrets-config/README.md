# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 166dea0221bd3615de68ddce153a25fadfc54cc7
kustomize build ./platform/external-secrets-config --enable-helm
```
