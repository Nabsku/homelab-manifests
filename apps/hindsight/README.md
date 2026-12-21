# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e168676467b9664b5f571282ffea74e84828d49d
kustomize build ./apps/hindsight --enable-helm
```
