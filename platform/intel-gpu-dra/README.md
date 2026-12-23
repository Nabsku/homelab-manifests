# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 97724520dae4c9eea5b225bb73e70a47b480d27e
kustomize build ./platform/intel-gpu-dra --enable-helm
```
