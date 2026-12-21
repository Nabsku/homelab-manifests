# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout be156e83e18997d860682befef25c8c79bcc21d2
kustomize build ./apps/paperless --enable-helm
```
