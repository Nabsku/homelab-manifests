# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f490e92dcb5e82c6e0c56ed1a2c542ca6785790d
kustomize build ./apps/protect-stream --enable-helm
```
