# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 054c57ef84432c7fef6513c7933864e569d72e94
kustomize build ./platform/prometheus-auth --enable-helm
```
