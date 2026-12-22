# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 63543015e94b0a5c69d34a794decbe87970b14f4
kustomize build ./platform/kyverno-policies --enable-helm
```
