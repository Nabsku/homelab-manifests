# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 39bf3985b5ead136e959996d780adde210cbbc0e
kustomize build ./platform/burrito-services --enable-helm
```
