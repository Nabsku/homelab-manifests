# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 5fa175ff42164a8cb140b5f2847a74238773f91e
kustomize build ./apps/speech-to-text --enable-helm
```
