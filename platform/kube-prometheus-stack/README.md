# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 217e49104db414fcc57ff72007834d9e74e5db06
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
