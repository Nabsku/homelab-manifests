# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 1871f59d8240085649ac0e87222ec4163b128457
kustomize build ./platform/kyverno-policies --enable-helm
```
