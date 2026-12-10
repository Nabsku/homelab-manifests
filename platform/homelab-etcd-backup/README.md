# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9905d48dba0a36ad551619fc494387812604d194
kustomize build ./platform/homelab-etcd-backup --enable-helm
```
