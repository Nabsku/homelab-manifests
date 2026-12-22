# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 34be9a3ca5baf26b012769e52f61ae007bec62ea
kustomize build ./platform/vmauth --enable-helm
```
