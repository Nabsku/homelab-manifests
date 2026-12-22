# Manifest Hydration

To hydrate the manifests in this repository, run the following commands:

```shell
git clone https://github.com/Nabsku/homelab-manifests.git
# cd into the cloned directory
git checkout cf52e57098d888d75f6eb11b883ba80227b6f370
kustomize build ./platform/node-exporter --enable-helm
```
