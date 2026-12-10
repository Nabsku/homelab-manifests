# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b4615bbb043b398bd2c513a63e077dd2d06749ba
kustomize build ./platform/prometheus-auth --enable-helm
```
