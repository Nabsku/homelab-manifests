# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0696257c46edbd7215d25432cd0a1cdfcd159653
kustomize build ./apps/hermes-default --enable-helm
```
