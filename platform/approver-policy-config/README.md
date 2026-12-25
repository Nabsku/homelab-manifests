# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f5ef9fd9b784873ce30312994bf6478aa7bfc76d
kustomize build ./platform/approver-policy-config --enable-helm
```
