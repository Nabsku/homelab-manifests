# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4b11d754e7ef2bb91843a258eb6f286b17a6cdbb
kustomize build ./apps/executor --enable-helm
```
