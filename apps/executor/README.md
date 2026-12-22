# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4ab9a4365da8d500dda6e03a4df7e29949696501
kustomize build ./apps/executor --enable-helm
```
