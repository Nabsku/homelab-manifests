# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout d75e94f493d828f505b01e2ac6a47a2b2a366728
kustomize build ./platform/gitops-promoter --enable-helm
```
