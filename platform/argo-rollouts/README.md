# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 72c89adc3f012a7b76d2abcd1ccf1d9a89ccbeed
kustomize build ./platform/argo-rollouts --enable-helm
```
