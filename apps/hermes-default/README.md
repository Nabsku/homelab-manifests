# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6cdca25db1d351199d712744531c766c52688205
kustomize build ./apps/hermes-default --enable-helm
```
