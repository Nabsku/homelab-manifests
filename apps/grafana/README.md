# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 37941bac3ae1edbc416b62683aee78adad7987a3
kustomize build ./apps/grafana --enable-helm
```
