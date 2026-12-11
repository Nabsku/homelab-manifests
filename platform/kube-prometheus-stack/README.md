# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8eaf991cf13b4d7f3c849a5f512add5c8c18ee45
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
