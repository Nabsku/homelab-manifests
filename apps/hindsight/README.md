# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3f32999376490ab359b656cb723adc20223f67a7
kustomize build ./apps/hindsight --enable-helm
```
