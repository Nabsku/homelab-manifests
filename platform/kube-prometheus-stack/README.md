# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e9ef60144c325c029959b16613f87ce97b00139d
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
