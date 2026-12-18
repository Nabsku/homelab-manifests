# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 226d51412125c990323f145b25477df4a1e88568
kustomize build ./platform/kyverno-policies --enable-helm
```
