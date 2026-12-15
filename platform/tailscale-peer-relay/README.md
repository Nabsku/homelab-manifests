# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6b55f8bc82ac26fc85c40a8e9b050829200d855a
kustomize build ./platform/tailscale-peer-relay --enable-helm
```
