# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout f1ad5b1a7bd645cbbbfa2c177523ceb070ec1d6d
kustomize build ./apps/speech-to-text --enable-helm
```
