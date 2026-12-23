# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 32d1ac92e3083bf3867338f6d9b3d7473f6d706a
kustomize build ./platform/approver-policy-config --enable-helm
```
