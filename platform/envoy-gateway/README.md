# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout af48ad356ddb090ad92964d838be704789c9cf78
kustomize build ./platform/envoy-gateway --enable-helm
```
