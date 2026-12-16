# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2502650d9bbb170dd440db8293b041a3c35bc6b5
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
