# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bd434d7d6ee958ca8387936b183dc3c383da5c6a
kustomize build ./platform/trust-manager-config --enable-helm
```
