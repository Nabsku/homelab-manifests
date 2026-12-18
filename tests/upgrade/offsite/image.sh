#!/usr/bin/env bash
# Run only in the temporary builder's rescue system.
set -euo pipefail

read -r _ _ server _ <<< "${SSH_CONNECTION:?expected a rescue SSH session}"
test "$server" = "${1:?expected builder IP}"
test -b /dev/sda
test -z "$(lsblk -nr -o MOUNTPOINT /dev/sda | tr -d '[:space:]')"
curl -fsSL https://factory.talos.dev/image/376567988ad370138ad8b2698212367b8edcb69b5fd68c80be1f2ec7d603b4ba/v1.14.8/hcloud-amd64.raw.xz -o /tmp/talos.raw.xz
echo '192b970e4813c5000e6fcd1bfafc356f4a1b1ee0a5d89d71e6fb533f0f259c26  /tmp/talos.raw.xz' | sha256sum -c -
xz -dc /tmp/talos.raw.xz | dd of=/dev/sda bs=4M conv=fsync status=none
sync
