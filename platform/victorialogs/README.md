# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cb97f485be5d56a7f2bcba188d1f7c5cef0a8410
kustomize build ./platform/victorialogs --enable-helm
```
