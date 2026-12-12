# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d4c0aaf2c99641d58b2787a6d42eef91c44d8514
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
