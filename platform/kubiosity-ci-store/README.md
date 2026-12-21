# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5382f74873064f3940c64d990ee9c38cc23cd245
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
