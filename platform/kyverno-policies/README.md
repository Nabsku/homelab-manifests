# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ac9d888b01892ba2b2ac8bd850e0378eff70797b
kustomize build ./platform/kyverno-policies --enable-helm
```
