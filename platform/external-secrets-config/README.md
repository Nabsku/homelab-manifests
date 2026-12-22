# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a701d57abeba8cb1c19515d4d203cad38a945e34
kustomize build ./platform/external-secrets-config --enable-helm
```
