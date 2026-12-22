# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e97a947fd1a7076128c9ccffe22554eb88bb1c31
kustomize build ./platform/vmauth --enable-helm
```
