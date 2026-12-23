# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 678dd9dd1fbd1abdf87724e759972e8af8b0d23b
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
