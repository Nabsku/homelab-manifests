# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 0bf6cca8f0e4fe1b1a5e1fd82bfc9034ddaa9b91
kustomize build ./platform/kubiosity-ci-store --enable-helm
```
