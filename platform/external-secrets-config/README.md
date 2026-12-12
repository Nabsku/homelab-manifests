# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3b4650481f0d7e8ce0216ea0926146e852d7b274
kustomize build ./platform/external-secrets-config --enable-helm
```
