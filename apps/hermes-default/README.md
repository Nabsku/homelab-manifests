# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 99746b9f733e887b99d38d9c70a6307493aacf51
kustomize build ./apps/hermes-default --enable-helm
```
