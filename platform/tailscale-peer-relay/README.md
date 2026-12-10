# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cc08732d9b2d8923b753e5b275ae6b03004a5a5e
kustomize build ./platform/tailscale-peer-relay --enable-helm
```
