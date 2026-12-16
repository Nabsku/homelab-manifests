# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e12891d84ebc6e78fa66d6a12454cf9b8f4bbbe7
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
