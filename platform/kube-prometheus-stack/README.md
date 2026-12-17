# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9c7577a5f610ce2b4dadccee46aa4faa187073c6
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
