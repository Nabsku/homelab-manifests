# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout e94c785627dd87e359248f5e4fc8ca09f0a2c8f4
kustomize build ./platform/chaski --enable-helm
```
