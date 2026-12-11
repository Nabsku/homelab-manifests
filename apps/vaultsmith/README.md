# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout 3af90c5657dca2eb7400c98d51edd7a0e7c319fd
kustomize build ./apps/vaultsmith --enable-helm
```
