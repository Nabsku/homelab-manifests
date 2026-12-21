# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2f811c621d7b64ddbbe0c263cfdfba7bee147179
kustomize build ./apps/surplus-repricer --enable-helm
```
