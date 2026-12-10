# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 20aef42f5b486814ea4e1ea9ac918a4721459399
kustomize build ./platform/longhorn-config --enable-helm
```
