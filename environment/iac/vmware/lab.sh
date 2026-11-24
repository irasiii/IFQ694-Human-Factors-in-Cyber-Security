#!/usr/bin/env bash
# lab.sh — VMware lifecycle + Ansible from WSL (alternative to lab.ps1).
#
# Drives vmrun.exe (Windows) from inside WSL via its /mnt/c path, then runs
# Ansible locally in WSL. Same lab as lab.ps1: Kali (SET) + Ubuntu
# (GoPhish+MailHog) on the isolated VMnet2 (192.168.153.0/24, no NAT).
#
#   ./lab.sh up | down | status | snapshot | revert
#
# SAFETY: VMnet2 has no internet route. Fictional targets only. Review first.
set -euo pipefail

# ---- configuration (edit to match your machine) --------------------------
VMRUN='/mnt/c/development/software/VMware/VMware Workstation/vmrun.exe'
KALI_VMX='D:\k8s\kali\kali.vmx'       # Windows path, as vmrun expects
UBUNTU_VMX='D:\k8s\ubuntu\ubuntu.vmx'
SNAP_NAME='clean-lab-ready'
ANSIBLE_DIR="$(cd "$(dirname "$0")/../ansible" && pwd)"

vmrun() { "$VMRUN" -T ws "$@"; }

wait_ssh() {  # $1 = ip
  echo "   waiting for SSH on $1 ..."
  for _ in $(seq 1 36); do
    if nc -z -w2 "$1" 22 2>/dev/null; then echo "   SSH up on $1"; return 0; fi
    sleep 5
  done
  echo "   WARN: SSH not up on $1" >&2
}

case "${1:-status}" in
  up)
    vmrun start "$KALI_VMX" gui || true
    vmrun start "$UBUNTU_VMX" gui || true
    wait_ssh 192.168.153.20
    wait_ssh 192.168.153.10
    ( cd "$ANSIBLE_DIR" && ansible-playbook -i inventory.vmware.ini site.yml --limit services )
    ( cd "$ANSIBLE_DIR" && ansible-playbook -i inventory.vmware.ini site.yml --limit attacker )
    echo "MailHog http://192.168.153.20:8025   GoPhish https://192.168.153.20:3333"
    ;;
  down)     vmrun stop "$KALI_VMX" soft || true; vmrun stop "$UBUNTU_VMX" soft || true ;;
  status)   "$VMRUN" list ;;
  snapshot) vmrun snapshot "$KALI_VMX" "$SNAP_NAME"; vmrun snapshot "$UBUNTU_VMX" "$SNAP_NAME" ;;
  revert)   vmrun revertToSnapshot "$KALI_VMX" "$SNAP_NAME"; vmrun revertToSnapshot "$UBUNTU_VMX" "$SNAP_NAME" ;;
  *) echo "usage: $0 {up|down|status|snapshot|revert}"; exit 1 ;;
esac
