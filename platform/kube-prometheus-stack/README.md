# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2122cdb0bf251d03e2c2f43804f177f6bc899bc4
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
