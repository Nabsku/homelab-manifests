# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9449c90fd854939ff116cc332f2a15f12f44adb8
kustomize build ./platform/tailscale-peer-relay --enable-helm
```
