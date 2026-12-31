# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 79413a59c513083908bbe6ca13638c66ca03af0f
kustomize build ./platform/vmauth --enable-helm
```
