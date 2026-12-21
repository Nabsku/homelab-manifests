# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9d7d3c69b9f8bd3bcd03366de3a6396e355b7692
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
