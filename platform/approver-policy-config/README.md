# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 7cda1e5950ad642effbb48dab3ae2fa618ca61c6
kustomize build ./platform/approver-policy-config --enable-helm
```
