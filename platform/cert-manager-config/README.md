# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 15e991650a36a30ca63d2b4984f800ceff171148
kustomize build ./platform/cert-manager-config --enable-helm
```
