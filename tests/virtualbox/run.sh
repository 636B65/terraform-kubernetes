#!/usr/bin/env bash
# Runs virtualbox/scripts/vm.sh with fake VBoxManage, curl and xorriso, so the
# image download, VM creation and deletion are tested without VirtualBox.
# Usage: tests/virtualbox/run.sh   (run from anywhere)
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/virtualbox/scripts/vm.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/www"
export FAKE="$work" PATH="$work/bin:$PATH"
log="$work/calls.log"

cat > "$work/bin/VBoxManage" <<'SH'
#!/usr/bin/env bash
echo "VBoxManage $*" >> "$FAKE/calls.log"
[[ "${FAIL_ON:-}" != "$1" ]] || { echo "VBoxManage: error: $1 failed" >&2; exit 1; }
case "$1" in
  showvminfo)
    [[ -f "$FAKE/registered" ]] || { echo "VBoxManage: error: Could not find a registered machine" >&2; exit 1; }
    printf '%s\n' "CfgFile=\"$FAKE/vm/vm.vbox\"" 'VMState="poweroff"' "\"SCSI-0-0\"=\"$FAKE/vm/disk.vdi\"" ;;
  import) touch "$FAKE/registered" ;;
  unregistervm) rm "$FAKE/registered" ;;
esac
SH
cat > "$work/bin/xorriso" <<'SH'
#!/usr/bin/env bash
while (($#)); do [[ "$1" != -output ]] || touch "$2"; shift; done
SH
# curl [options] [-o file] <url>: serves $FAKE/www/<last path segment>.
cat > "$work/bin/curl" <<'SH'
#!/usr/bin/env bash
echo "curl $*" >> "$FAKE/calls.log"
out=/dev/stdout
while (($# > 1)); do [[ "$1" != -o ]] || out="$2"; shift; done
cat "$FAKE/www/${1##*/}" > "$out"
SH
chmod +x "$work/bin"/*

fail() { echo "FAIL: $*" >&2; cat "$log" "$work/out" >&2; exit 1; }
downloads() { grep -c '^curl .*\.ova$' "$log" || true; }

export VBOXMANAGE=VBoxManage VM_NAME=vm WORK_DIR="$work/vms" OVA="$work/vms/image.ova"
export CPU=2 MEMORY_MB=2048 DISK_GB=20 NETWORK_TYPE=bridged NETWORK_NAME=eth0
export USERDATA_B64=eA== METADATA_B64=eA== NETWORK_CONFIG_B64=eA==
export OVA_SOURCE=https://images.test/ubuntu.ova
run() { bash "$script" "$@" > "$work/out" 2>&1; }

echo "== image: downloaded once, and again only when it does not match"
echo good > "$work/www/ubuntu.ova"
(cd "$work/www" && sha256sum ubuntu.ova > SHA256SUMS)
run image || fail "download"
run image || fail "existing image"
[[ "$(downloads)" == 1 ]] || fail "a verified image was downloaded again"
echo damaged > "$OVA"
run image || fail "a damaged image was not replaced"
[[ "$(cat "$OVA")" == good && "$(downloads)" == 2 ]] || fail "the damaged image is still there"

echo "== image: a bad download fails and is not kept"
rm "$OVA"
echo tampered > "$work/www/ubuntu.ova"
if run image; then fail "a download with a wrong checksum was accepted"; fi
[[ ! -e "$OVA" && ! -e "$OVA.part" ]] || fail "the bad download was kept"

echo "== image: a local file is never replaced"
echo local > "$work/local.ova"
if OVA_SOURCE="$work/local.ova" OVA="$work/local.ova" OVA_SHA256=00 run image; then fail "wrong checksum accepted"; fi
[[ "$(cat "$work/local.ova")" == local ]] || fail "the local file was changed"

echo "== create and destroy"
run create || fail "create"
grep -q '^VBoxManage startvm vm --type headless$' "$log" || fail "not started"
if run create; then fail "created a VM twice"; fi
[[ -f "$work/registered" ]] || fail "the existing VM was deleted by a second create"
run destroy || fail "destroy"
[[ ! -e "$work/registered" && ! -e "$WORK_DIR/vm" ]] || fail "destroy left files"

echo "== a failed create leaves nothing behind, so the next one works"
for step in import modifyvm startvm; do
  if FAIL_ON=$step run create; then fail "$step: create succeeded"; fi
  [[ ! -e "$work/registered" && ! -e "$WORK_DIR/vm" ]] || fail "$step: the unfinished VM is left"
done
run create || fail "create after a failed one"
echo "OK"
