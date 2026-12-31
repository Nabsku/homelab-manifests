# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5a3633ef1344969ec3e4eb139c742ed4c0b42e48
kustomize build ./apps/hindsight-check --enable-helm
```
