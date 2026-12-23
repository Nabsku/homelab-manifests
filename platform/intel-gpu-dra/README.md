# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d572631c93b667d4e91d75ca2285a1a50f1ac2e6
kustomize build ./platform/intel-gpu-dra --enable-helm
```
