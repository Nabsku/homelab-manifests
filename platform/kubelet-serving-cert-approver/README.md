# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3cc5b8d3ca36e13d09dfb5d1d6caf0db17d71db6
kustomize build ./platform/kubelet-serving-cert-approver --enable-helm
```
