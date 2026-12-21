# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cc2d347740326c3f25c5873ef3554abd60feea99
kustomize build ./apps/gpu-intel-check --enable-helm
```
