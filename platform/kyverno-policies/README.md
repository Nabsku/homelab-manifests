# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout ed232f45a28c09c3c61e23d4942158a774aba3dc
kustomize build ./platform/kyverno-policies --enable-helm
```
