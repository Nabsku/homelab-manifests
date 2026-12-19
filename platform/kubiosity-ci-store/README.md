# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 505d1f56d3260b04f24b3a9cd12f403067ec3373
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
