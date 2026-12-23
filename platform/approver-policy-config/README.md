# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5400c01d2ff4b67915d622e40191d4df7a61fc52
kustomize build ./platform/approver-policy-config --enable-helm
```
