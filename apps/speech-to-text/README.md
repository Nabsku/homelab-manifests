# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2fd100f3f4e49f19ff47144d15ccf7a34ecba4b9
kustomize build ./apps/speech-to-text --enable-helm
```
