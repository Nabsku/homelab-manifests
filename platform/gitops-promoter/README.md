# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4a77e49643adee922f6c1027bf18277e705bcd75
kustomize build ./platform/gitops-promoter --enable-helm
```
