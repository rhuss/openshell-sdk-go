# shellcheck shell=bash
# SPDX-License-Identifier: Apache-2.0

# core-registry.sh: sourced by start-gateway.sh and open-bump-pr.sh.
#
# Releases since the move to Quay are on quay.io/ai-openshell; older ones stay
# on ghcr.io/nvidia/openshell for good. core_registries lists both, newest
# first.
#
# core_manifest_status <registry> <image> <version> prints the HTTP status of
# the manifest lookup for <registry>/<image>:<version> (200 published, 404 not
# published), or fails when the lookup itself fails (no token, no connection).
#
# core_registry <version> prints the registry that holds the core gateway
# image <version> (X.Y.Z or X.Y.Z-pre.N), or fails when neither has it yet.
core_registries="quay.io/ai-openshell ghcr.io/nvidia/openshell"

core_manifest_status() {
  local accept='Accept: application/vnd.oci.image.index.v1+json,application/vnd.docker.distribution.manifest.list.v2+json,application/vnd.oci.image.manifest.v1+json'
  local host=${1%%/*} repo=${1#*/}/$2 token status
  local auth=()
  case $host in
  quay.io) ;;
  ghcr.io)
    token=$(curl -fsS "https://ghcr.io/token?scope=repository:$repo:pull" | jq -r .token) || return 1
    auth=(-H "Authorization: Bearer $token")
    ;;
  *) echo "ERROR: core_manifest_status: unknown registry $1" >&2; return 1 ;;
  esac
  status=$(curl -sS -o /dev/null -w '%{http_code}' ${auth[@]+"${auth[@]}"} -H "$accept" \
    "https://$host/v2/$repo/manifests/$3") || return 1
  echo "$status"
}

core_registry() {
  local r
  for r in $core_registries; do
    if [ "$(core_manifest_status "$r" gateway "$1" 2>/dev/null)" = 200 ]; then
      echo "$r"
      return
    fi
  done
  return 1
}
