#!/usr/bin/env bash
# Runs the bundle play of ansible/site.yml on localhost: a bundle is unpacked
# once, and a rebuilt one replaces it.
# Usage: tests/offline-bundle.sh   (needs ansible-core; run from anywhere)
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bundle"

# Only that play: the others need real VMs and the role.
python3 - "$repo/ansible/site.yml" "$work/play.yml" <<'PY'
import sys
import yaml
plays = [p for p in yaml.safe_load(open(sys.argv[1])) if p["name"] == "Install the offline bundle"]
assert len(plays) == 1
yaml.safe_dump(plays, open(sys.argv[2], "w"))
PY
cat > "$work/inventory.yml" <<YAML
k8s_control_plane:
  hosts:
    node:
      ansible_connection: local
      ansible_become: false
      kubernetes_offline_mode: true
      offline_bundle: $work/bundle.tar
      kubernetes_offline_assets_directory: $work/node
k8s_workers:
YAML

pack() { echo "$1" > "$work/bundle/VERSIONS"; tar -cf "$work/bundle.tar" -C "$work/bundle" .; }
play() { ansible-playbook -i "$work/inventory.yml" "$work/play.yml" > "$work/out" || { cat "$work/out"; exit 1; }; }
fail() { echo "FAIL: $*" >&2; cat "$work/out" >&2; exit 1; }

pack old
play
[[ "$(cat "$work/node/VERSIONS")" == old ]] || fail "the bundle was not unpacked"
play
grep -q 'changed=0 ' "$work/out" || fail "the same bundle was unpacked again"
pack new
play
[[ "$(cat "$work/node/VERSIONS")" == new ]] || fail "the rebuilt bundle was not unpacked"
echo "OK"
