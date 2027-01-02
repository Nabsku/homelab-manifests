#!/usr/bin/env bash
set -euo pipefail
base="${BASE:-origin/main}"
out="$PWD/.cache/render-diff"
rm -rf "$out"
mkdir -p "$out/rendered/base" "$out/rendered/head"
git worktree add --quiet --detach "$out/worktree" "$base"
trap 'git worktree remove --force "$out/worktree"' EXIT
"$out/worktree/scripts/render.sh" "$out/rendered/base" >/dev/null
scripts/render.sh "$out/rendered/head" >/dev/null
bash scripts/image-list.sh "$out/rendered/base" "$out/worktree" >"$out/base-images.txt"
bash scripts/image-list.sh "$out/rendered/head" "$PWD" >"$out/head-images.txt"
LC_ALL=C comm -13 "$out/base-images.txt" "$out/head-images.txt" >"$out/images.txt"
for side in base head; do
  for file in "$out/rendered/$side"/*.yaml; do
    app="$(basename "$file" .yaml)"
    mkdir -p "$out/$side/$app"
    # Secret values never reach the diff or its artifact.
    yq -i 'with(select(.kind == "Secret" and has("data")); .data[] = "redacted") | with(select(.kind == "Secret" and has("stringData")); .stringData[] = "redacted")' "$file"
    # yq adds .yml only to names without a dot, so CRD names need it explicitly.
    (cd "$out/$side/$app" && yq --split-exp '.kind + "_" + (.metadata.namespace // "cluster") + "_" + .metadata.name + ".yml"' "$file")
  done
done
# Index the redacted documents by render root and object ID, not diff diagnostics.
(
  cd "$out"
  diff -ruN base head >diff.patch || test "$?" = 1
  find base head -type f -name '*.yml' | cut -d/ -f2- | sort -u |
    while IFS= read -r key; do
      if [[ ! -e base/$key ]]; then
        state=added
      elif [[ ! -e head/$key ]]; then
        state=removed
      elif cmp -s "base/$key" "head/$key"; then
        continue
      else
        test "$?" = 1 || exit 1
        state=changed
      fi
      id=${key#*/}
      printf '%s\t%s\t%s\n' "${key%%/*}" "$state" "${id%.yml}"
    done | sort >changes.tsv
)
# Objects whose change replaces running pods; CNPG and its Barman sidecar restart the database instances.
: >"$out/restarts.tsv"
while IFS=$'\t' read -r app state id; do
  [ "$state" = changed ] || continue
  case "${id%%_*}" in
    Deployment | DaemonSet | StatefulSet) path='.spec.template' ;;
    Cluster) path='select(.apiVersion == "postgresql.cnpg.io/v1") | .spec | pick(["imageName", "imageCatalogRef", "resources", "env", "envFrom", "affinity", "topologySpreadConstraints", "priorityClassName", "schedulerName", "podSecurityContext", "securityContext", "projectedVolumeTemplate", "ephemeralVolumeSource", "ephemeralVolumesSizeLimit", "plugins"])' ;;
    ObjectStore) path='.spec.instanceSidecarConfiguration' ;;
    Prometheus | Alertmanager) path='.spec' ;;
    ProxyClass) path='.spec.statefulSet' ;;
    *) continue ;;
  esac
  before=$(yq "$path" "$out/base/$app/$id.yml")
  after=$(yq "$path" "$out/head/$app/$id.yml")
  if [[ $before != "$after" ]]; then
    printf '%s\t%s\n' "$app" "$id" >>"$out/restarts.tsv"
  fi
done <"$out/changes.tsv"
# Argo CD Applications to promote: the longest app.yaml directory that owns each rendered file.
shopt -s nullglob
owners=$(for app in apps/*/app.yaml platform/*/app.yaml "$out/worktree"/{apps,platform}/*/app.yaml; do
  path=${app#"$out/worktree/"}
  if [[ $path != "$app" && -f $path ]]; then continue; fi
  name=$(yq -er .name "$app") || exit 1
  root=${path%/app.yaml}
  printf '%s\t%s\n' "${root//\//-}" "$name"
done | awk -F '\t' '{ print length($1) "\t" $0 }' | sort -rn | cut -f2-)
cut -f1 "$out/changes.tsv" | sort -u | while read -r rendered; do
  awk -F '\t' -v r="$rendered" 'r == $1 || index(r, $1 "-") == 1 { print $2; exit }' <<<"$owners"
done | sort -u >"$out/promotions.txt"
printf '%s objects changed\n' "$(wc -l <"$out/changes.tsv" | tr -d ' ')"
