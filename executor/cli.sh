set -euo pipefail
tmp=$(mktemp -d)
curl -fsSL --proto '=https' --proto-redir '=https' -o "$tmp/cli.tgz" \
  https://github.com/UsefulSoftwareCo/executor/releases/download/executor%402.0.0-beta.97/executor-2.0.0-beta.97-linux-x64.tgz
echo "d50a23339e3fb73db83249ded5be04cdc45a0619db85d77d6840812ac3365956  $tmp/cli.tgz" | sha256sum -c -
tar xzf "$tmp/cli.tgz" -C "$tmp"
export PATH="$tmp/package:$PATH"
