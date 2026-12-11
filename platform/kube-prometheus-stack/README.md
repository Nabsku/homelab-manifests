# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8f6d904f7c13760afb0d8acacd8dbc67ab0895d6
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
