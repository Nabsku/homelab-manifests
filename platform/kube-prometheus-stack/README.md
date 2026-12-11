# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 9faddb30723b1f9cb83686b196f93847d4168583
kustomize build ./platform/kube-prometheus-stack --enable-helm
```
