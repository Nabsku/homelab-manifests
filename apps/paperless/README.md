# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6e2a9232c2de2990aab41bf704f1c24cbae7b868
kustomize build ./apps/paperless --enable-helm
```
