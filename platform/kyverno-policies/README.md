# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9b8a00f99c9973a1fa0a1c3e4437da19c36bad27
kustomize build ./platform/kyverno-policies --enable-helm
```
