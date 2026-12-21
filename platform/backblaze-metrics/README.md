# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bb2766f809f368ae9656507790c45c26b8015e46
kustomize build ./platform/backblaze-metrics --enable-helm
```
