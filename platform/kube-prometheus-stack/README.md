# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7329224aae2f57b34bd40b93f7e353ce8164e4af
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
