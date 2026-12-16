# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dec6a53da4435a4bc822f52361287a8afce46eeb
kustomize build ./apps/protect-stream --enable-helm
```
