# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9cc2ced46fc99627f52bb360b856a2c7b27d7872
kustomize build ./apps/hindsight --enable-helm
```
