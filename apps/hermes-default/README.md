# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f82e03217bb812f1dc72d0c4d792b408d8ad9004
kustomize build ./apps/hermes-default --enable-helm
```
