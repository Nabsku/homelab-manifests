# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout fc59e7e5a128a68e0c84d379a80c52a9f8026727
kustomize build ./platform/trust-manager-config --enable-helm
```
