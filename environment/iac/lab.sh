#!/usr/bin/env bash
# lab.sh — one-command build/teardown for the IFQ694 A3 lab (Docker-primary).
#
# Run from WSL2 Ubuntu, from the environment/iac/ directory:
#     ./lab.sh up        # terraform apply + ansible verify
#     ./lab.sh down       # terraform destroy
#     ./lab.sh status     # show endpoints + container state
#
# SET runs separately inside the Kali WSL distro:
#     wsl -d kali-linux -- bash -lc 'cd "$PWD" && ansible-playbook -i localhost, -c local ansible/set-wsl.yml --ask-become-pass'
#
# Prereqs (in WSL2 Ubuntu): docker (Desktop integration), terraform >= 1.5,
# ansible, python3 with requests, community.docker collection.
# Nothing here is executed for you by the assignment — review first.
set -euo pipefail

cd "$(dirname "$0")"
TF_DIR="terraform"
ANSIBLE_DIR="ansible"

case "${1:-}" in
  up)
    echo "==> terraform init + apply (docker provider)"
    terraform -chdir="$TF_DIR" init -input=false
    terraform -chdir="$TF_DIR" apply -auto-approve
    echo "==> ansible verify (MailHog capture + GoPhish up)"
    ( cd "$ANSIBLE_DIR" && ansible-playbook -i inventory.docker.ini containers.yml )
    echo "==> endpoints:"
    terraform -chdir="$TF_DIR" output
    echo "==> Now provision SET inside Kali WSL (see header of this script)."
    ;;
  down)
    echo "==> terraform destroy"
    terraform -chdir="$TF_DIR" destroy -auto-approve
    ;;
  status)
    terraform -chdir="$TF_DIR" output || true
    docker ps --filter "name=ifq694-" --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
    ;;
  *)
    echo "usage: $0 {up|down|status}"
    exit 1
    ;;
esac
