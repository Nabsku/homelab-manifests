# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout de51052fddeb4d52397cccb38248933a98123d7f
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
