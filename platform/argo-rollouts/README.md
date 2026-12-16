# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d20359537a153275aa7ec9261f6106169a9d0f31
kustomize build ./platform/argo-rollouts --enable-helm
```
