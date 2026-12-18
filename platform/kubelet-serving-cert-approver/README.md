# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 4bbaeb3ed1394adb9101b845e6c4754a80408bd5
kustomize build ./platform/kubelet-serving-cert-approver --enable-helm
```
