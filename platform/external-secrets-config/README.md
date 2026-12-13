# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e856f97bccce84672007618d2902934ac6369322
kustomize build ./platform/external-secrets-config --enable-helm
```
