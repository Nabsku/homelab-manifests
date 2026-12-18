# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 778a4a41b55608873660e7f9fffd8c58f8b494b8
kustomize build ./platform/cloudflared --enable-helm
```
