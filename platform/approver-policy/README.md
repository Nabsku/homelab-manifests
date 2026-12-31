# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d254ce0541bfdfa24403bef024bfc938c036c9d6
kustomize build ./platform/approver-policy --enable-helm
```
