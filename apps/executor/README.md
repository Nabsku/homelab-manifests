# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a1c4d2f7c46fc8ad36b7cd9fbbaa4085e2114a0a
kustomize build ./apps/executor --enable-helm
```
