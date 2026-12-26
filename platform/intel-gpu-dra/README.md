# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 157ffba2e0845ad8eff7c1435bbb07e6baa8d6fb
kustomize build ./platform/intel-gpu-dra --enable-helm
```
