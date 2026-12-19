# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6549094a9b6810d7796f95100c1cd1e92fae2c09
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
