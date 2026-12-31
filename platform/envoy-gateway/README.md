# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a55d22c344c676524ecd60164b3bc8839aef0000
kustomize build ./platform/envoy-gateway --enable-helm
```
