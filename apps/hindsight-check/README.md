# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ab57607bcb4726cb496f8efffbeaf677309bab27
kustomize build ./apps/hindsight-check --enable-helm
```
