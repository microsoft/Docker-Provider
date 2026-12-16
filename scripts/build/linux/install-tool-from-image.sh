#!/usr/bin/env bash
set -euo pipefail

tool=${1:?Specify a tool name and Docker image}
shift
[[ $tool =~ ^[a-zA-Z0-9_-]+$ ]] || { echo "Invalid tool name: $tool" >&2; exit 1; }

binary=$(mktemp)
container=
trap 'rm -f "$binary"; [[ -z $container ]] || docker rm "$container" >/dev/null' EXIT
container=$(docker create --platform linux/amd64 "$@")
docker cp "$container:/usr/bin/$tool" "$binary"
sudo install -m 0755 "$binary" "/usr/local/bin/$tool"
