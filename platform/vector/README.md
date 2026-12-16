# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 6fefccd2502927f8cf062f505947add1027afca5
kustomize build ./platform/vector --enable-helm
```
