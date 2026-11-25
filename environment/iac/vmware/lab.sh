#!/usr/bin/env bash
# lab.sh - VMware lifecycle + Ansible from WSL (alternative to lab.ps1).
#
# Drives vmrun.exe (Windows) from inside WSL via its /mnt/c path, then runs
# Ansible locally in WSL. Same lab as lab.ps1: Kali (SET) + Ubuntu
# (GoPhish+MailHog) on the isolated VMnet2 (192.168.153.0/24, no NAT).
#
#   ./lab.sh clone | prepare | up | down | status | snapshot | revert
#
# SAFETY: VMnet2 has no NAT. Fictional targets only. The source VMs are never
# modified; clone/prepare only writes into D:\k8s.
set -euo pipefail

# ---- configuration (edit to match your machine) --------------------------
VMRUN='/mnt/c/development/software/VMware/VMware Workstation/vmrun.exe'
SOURCE_KALI_VMX='C:\Kali-zSecurity\Kali 2024 x64 Customized by zSecurity v1.0.15.vmx'
SOURCE_UBUNTU_VMX='F:\QUT\vm\ubuntu-20\Ubuntu 64-bit.vmx'
KALI_VMX='D:\k8s\kali\kali.vmx'
UBUNTU_VMX='D:\k8s\ubuntu\ubuntu.vmx'
SNAP_NAME='clean-lab-ready'
ANSIBLE_DIR="$(cd "$(dirname "$0")/../ansible" && pwd)"

vmrun() { "$VMRUN" -T ws "$@"; }

clone_vm() { # $1 = source vmx, $2 = dest vmx, $3 = name
  if [ ! -f "$1" ]; then echo "source VMX not found: $1" >&2; return 1; fi
  if [ -f "$2" ]; then echo "destination already exists: $2" >&2; return 0; fi
  mkdir -p "/mnt/d/k8s/$3"
  echo "==> full clone $3"
  vmrun clone "$1" "$2" full "-cloneName=$3"
}

prepare_vm() { # $1 = vmx, $2 = name, $3 = MAC
  python3 - "$1" "$2" "$3" <<'PY'
import sys
path, name, mac = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding='utf-8', errors='replace') as f:
    lines = [line.rstrip('\r\n') for line in f]
clean = []
for line in lines:
    if line.startswith('ethernet') and '.' in line.split()[0]:
        continue
    if (line.startswith('sharedFolder') or line.startswith('checkpoint.vmState') or
            line.startswith('powerType.suspend') or line.startswith('mks.enable3d') or
            line.startswith('svga.graphicsMemoryKB') or line.startswith('vmotion.svga.supports3D')):
        continue
    if line.startswith('displayName'):
        line = 'displayName = "%s"' % name
    clean.append(line)
if not any(line.startswith('displayName') for line in clean):
    clean.append('displayName = "%s"' % name)
clean += [
    'ethernet0.present = "TRUE"',
    'ethernet0.startConnected = "TRUE"',
    'ethernet0.allowGuestConnectionControl = "FALSE"',
    'ethernet0.connectionType = "custom"',
    'ethernet0.vnet = "VMnet2"',
    'ethernet0.virtualDev = "e1000"',
    'ethernet0.addressType = "static"',
    'ethernet0.address = "%s"' % mac,
    'ethernet0.pciSlotNumber = "33"',
    'ethernet0.generatedAddressOffset = "0"',
    'sharedFolder.maxNum = "0"',
    'mks.enable3d = "FALSE"',
    'svga.graphicsMemoryKB = "262144"',
]
with open(path, 'w', encoding='utf-8', newline='\n') as f:
    f.write('\n'.join(clean) + '\n')
PY
  local dir
  dir="$(dirname "$1")"
  rm -rf "$dir"/*.lck "$dir"/*.vmem "$dir"/*.nvram 2>/dev/null || true
  echo "==> prepared $1 for VMnet2 only"
}

wait_ssh() { # $1 = ip
  echo "   waiting for SSH on $1 ..."
  for _ in $(seq 1 36); do
    if nc -z -w2 "$1" 22 2>/dev/null; then echo "   SSH up on $1"; return 0; fi
    sleep 5
  done
  echo "   WARN: SSH not up on $1" >&2
}

case "${1:-status}" in
  clone)
    clone_vm "$SOURCE_KALI_VMX" "$KALI_VMX" kali
    clone_vm "$SOURCE_UBUNTU_VMX" "$UBUNTU_VMX" ubuntu
    echo 'clones created. Next: ./lab.sh prepare'
    ;;
  prepare)
    prepare_vm "$KALI_VMX" kali '00:50:56:2A:00:0A'
    prepare_vm "$UBUNTU_VMX" ubuntu '00:50:56:2A:00:14'
    ;;
  up)
    prepare_vm "$KALI_VMX" kali '00:50:56:2A:00:0A'
    prepare_vm "$UBUNTU_VMX" ubuntu '00:50:56:2A:00:14'
    vmrun start "$KALI_VMX" gui || true
    vmrun start "$UBUNTU_VMX" gui || true
    wait_ssh 192.168.153.20
    wait_ssh 192.168.153.10
    ( cd "$ANSIBLE_DIR" && ansible-playbook -i inventory.vmware.ini site.yml --limit services )
    ( cd "$ANSIBLE_DIR" && ansible-playbook -i inventory.vmware.ini site.yml --limit attacker )
    echo 'MailHog http://192.168.153.20:8025   GoPhish https://192.168.153.20:3333'
    ;;
  down)
    vmrun stop "$KALI_VMX" soft || true
    vmrun stop "$UBUNTU_VMX" soft || true
    ;;
  status)
    "$VMRUN" list
    ;;
  snapshot)
    vmrun snapshot "$KALI_VMX" "$SNAP_NAME"
    vmrun snapshot "$UBUNTU_VMX" "$SNAP_NAME"
    ;;
  revert)
    vmrun revertToSnapshot "$KALI_VMX" "$SNAP_NAME"
    vmrun revertToSnapshot "$UBUNTU_VMX" "$SNAP_NAME"
    ;;
  *)
    echo "usage: $0 {clone|prepare|up|down|status|snapshot|revert}" >&2
    exit 1
    ;;
esac
