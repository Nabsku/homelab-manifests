# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 247c6a447c15c71c4e6ee08ea699ad02912acb8f
kustomize build ./apps/homepage --enable-helm
```
