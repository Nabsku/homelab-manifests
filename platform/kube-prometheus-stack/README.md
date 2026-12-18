# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8f8712cd0bf816bd4ed85a51581b3ba0a09ba98d
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
