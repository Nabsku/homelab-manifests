# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout c7f00857ba1305191201291795d9212aba8995bd
kustomize build ./platform/metrics-server --enable-helm
```
