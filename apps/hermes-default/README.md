# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 01c7da26397fc9add035ebf7094e45bb3aeda851
kustomize build ./apps/hermes-default --enable-helm
```
