#!/usr/bin/env bash
# Run only in the temporary builder's rescue system.
set -euo pipefail

read -r _ _ server _ <<< "${SSH_CONNECTION:?expected a rescue SSH session}"
test "$server" = "${1:?expected builder IP}"
test -b /dev/sda
mounts=$(lsblk -nr -o MOUNTPOINT /dev/sda | tr -d '[:space:]')
test -z "$mounts"
# Talos Factory: siderolabs/iscsi-tools and siderolabs/util-linux-tools.
curl -fsSL https://factory.talos.dev/image/613e1592b2da41ae5e265e8789429f22e121aab91cb4deb6bc3c0b6262961245/v1.14.8/hcloud-amd64.raw.xz -o /tmp/talos.raw.xz
echo '94913888cfba23e6b951bc489b9c29bda1cd82d9ce5c8cb9cf4976d240bdc657  /tmp/talos.raw.xz' | sha256sum -c -
xz -dc /tmp/talos.raw.xz | dd of=/dev/sda bs=4M conv=fsync status=none
sync
