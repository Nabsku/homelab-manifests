# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c37b5fb81f922762c48005301d99fd0ca11539e1
kustomize build ./apps/iron-proxy --enable-helm
```
