# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e8b61f0e3f2ac7a7667911e95a3e6aa8515364f2
kustomize build ./platform/victorialogs --enable-helm
```
