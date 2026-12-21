# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 8900e6668d8f191d61cd13d5138631e75269a532
kustomize build ./apps/whisper-check --enable-helm
```
