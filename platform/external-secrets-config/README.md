# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 233459b16d58711abbd6f0457894071bb50bbb96
kustomize build ./platform/external-secrets-config --enable-helm
```
