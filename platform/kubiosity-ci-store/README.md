# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout a9fcdeb78c75f9789758c59c8a4e59b6204523cc
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
