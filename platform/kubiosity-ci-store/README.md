# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a351d880491b58651425f15cdbd3f16d43f3e266
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
