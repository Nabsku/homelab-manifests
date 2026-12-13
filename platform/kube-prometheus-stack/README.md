# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d32084aa6e93027c637ec40106ab5adb39127729
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
