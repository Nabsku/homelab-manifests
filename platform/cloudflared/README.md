# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a4fdffe297d63752ee265e1c07ea53991da93392
kustomize build ./platform/cloudflared --enable-helm
```
