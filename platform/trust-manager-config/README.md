# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f85bc1b9ae505e036debde52d2ed366eb141cb20
kustomize build ./platform/trust-manager-config --enable-helm
```
