# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2b76d883f65c87e29d3aa2f8ee109bc9cd7ae1a6
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
