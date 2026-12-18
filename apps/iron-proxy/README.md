# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 91d2a4b81101c0212e13822f2cb212bb425fc055
kustomize build ./apps/iron-proxy --enable-helm
```
