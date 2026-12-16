# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dc05a412a2ba143e3eb60c6e9a4570c3e646f51e
kustomize build ./platform/burrito --enable-helm
```
