# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 443ae9f7f491d8793cb5dfba624fde7415054d87
kustomize build ./platform/burrito-services --enable-helm
```
