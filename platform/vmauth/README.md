# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 47e5aeaf0465669f06bac8c3c16a551dbed8cf1e
kustomize build ./platform/vmauth --enable-helm
```
