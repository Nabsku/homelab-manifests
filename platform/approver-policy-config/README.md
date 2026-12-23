# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 207d5bb4a94d24eb841ed23e479798206ef3adf8
kustomize build ./platform/approver-policy-config --enable-helm
```
