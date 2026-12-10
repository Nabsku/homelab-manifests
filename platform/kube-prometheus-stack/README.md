# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 703790eebbf1074c3cd725c9ccaf96d0a0321abc
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
