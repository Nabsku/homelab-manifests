# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6dd100ac8adcb36fe7dc03ac7f808a0756a852a3
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
