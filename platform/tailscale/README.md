# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 46f0be3fcda87b249bb91e9747219ab48824b797
kustomize build ./platform/tailscale --enable-helm
```
