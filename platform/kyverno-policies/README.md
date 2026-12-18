# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout bdd2e5a153eb2f07f03070577e3622f7480c7574
kustomize build ./platform/kyverno-policies --enable-helm
```
