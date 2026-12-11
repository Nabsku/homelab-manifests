# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d1f20e863312ff35331863811f7c05328c152779
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
