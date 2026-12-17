# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f087bbb2d09df3fc9254a194823b6af3f9cb100b
kustomize build ./platform/external-secrets-config --enable-helm
```
