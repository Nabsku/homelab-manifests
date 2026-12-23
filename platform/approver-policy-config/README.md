# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout dcadd4b24e9f24a924ceeec85d4daca28d1ec2c3
kustomize build ./platform/approver-policy-config --enable-helm
```
