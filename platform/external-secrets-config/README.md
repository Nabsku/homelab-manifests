# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 98ffc5799d9497d033b3edaa54fd271c3b759cc9
kustomize build ./platform/external-secrets-config --enable-helm
```
