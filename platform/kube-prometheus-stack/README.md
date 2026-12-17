# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3346855850f99a971920200e09d9903311c03000
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
