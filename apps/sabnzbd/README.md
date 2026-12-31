# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0fc98489cbf0190ac585abf815a4aa81684191f4
kustomize build ./apps/sabnzbd --enable-helm
```
