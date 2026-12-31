# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2dbc5814aa339604b6acad72da6a69b666546f7c
kustomize build ./platform/vmauth --enable-helm
```
