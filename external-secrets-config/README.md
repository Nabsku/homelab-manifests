# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 033db744ed408ed28f9343516e905ed18c5d0788
kustomize build ./platform/external-secrets-config --enable-helm
```
