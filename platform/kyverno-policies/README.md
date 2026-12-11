# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0cfa71197ab2b134d35adc704ff1eb3c79d084ba
kustomize build ./platform/kyverno-policies --enable-helm
```
