# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b0cedb06e381fe8bd9bc5c5ed4a6682573f4f02a
kustomize build ./apps/protect-stream --enable-helm
```
