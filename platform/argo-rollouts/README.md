# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0f63e6acadb5714af3fac7acf7707c458cda5a06
kustomize build ./platform/argo-rollouts --enable-helm
```
