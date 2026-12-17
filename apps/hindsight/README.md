# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout b84525f8e381a39032c6f63a3ce8e5fa4121c879
kustomize build ./apps/hindsight --enable-helm
```
