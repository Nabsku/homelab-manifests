# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a5dc790858674b4638ed181f279633575f1980bb
kustomize build ./platform/envoy-gateway --enable-helm
```
