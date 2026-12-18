# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3601c90243159637ed87e7556add35606ed4f29b
kustomize build ./platform/kyverno-policies --enable-helm
```
