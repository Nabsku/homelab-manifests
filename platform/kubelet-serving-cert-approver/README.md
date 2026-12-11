# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 11e93f40b045aac5cf64546366bb2ece6595f386
kustomize build ./platform/kubelet-serving-cert-approver --enable-helm
```
