# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 2f002cde2ef7b76627ae03b069e395ef9afd0b9b
kustomize build ./platform/vmauth --enable-helm
```
