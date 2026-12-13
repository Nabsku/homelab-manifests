# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 20a0b3289c0e26dd70c4ac65c13a5859050556f3
kustomize build ./platform/homelab-etcd-backup --enable-helm
```
