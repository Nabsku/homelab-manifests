# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 997643a29f00c360e3a96a13728192a2d6cb3cec
kustomize build ./platform/envoy-gateway --enable-helm
```
