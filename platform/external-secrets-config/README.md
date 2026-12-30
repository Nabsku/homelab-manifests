# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c947de6dafe7e2f38d2e0a35c4b5d2b7ea897a29
kustomize build ./platform/external-secrets-config --enable-helm
```
