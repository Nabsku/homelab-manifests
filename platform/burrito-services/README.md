# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout aa5828088f312f4e83318041c9e2255cb0ceaf8e
kustomize build ./platform/burrito-services --enable-helm
```
