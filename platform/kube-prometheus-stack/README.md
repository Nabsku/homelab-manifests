# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5cb222ae24d62de3992ef5fa72c06afd1545302a
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
