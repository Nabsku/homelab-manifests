# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ed47c053334842af642837bf73d445c3847f6728
kustomize build ./platform/burrito-services --enable-helm
```
