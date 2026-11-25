# IFQ694 A3 — Infrastructure as Code for the isolated lab

Build the phishing/IR lab reproducibly with **Terraform + Ansible**. Everything here is an **artifact for the assignment** — review it and run it only inside your own isolated lab. Targets, people and domains are **fictional**; the lab network has **no internet route**.

> This folder documents *how to build* the lab. Record the *results* (IPs, versions, screenshots) on the Confluence **Lab setup** page and in `environment/` + `environment/diagrams/`.

## Pick the path that matches your machine

| Your host | Primary path | VM engine | Where SET runs |
|---|---|---|---|
| **Windows 10/11 Home** (no Hyper-V) + WSL2 + Docker Desktop | **`terraform/` (docker provider)** | Docker containers | **Kali WSL distro** |
| **VMware Workstation Pro** (full VMs on VMnet2) | **`vmware/` (vmrun + Ansible)** | real VMs (VMware) | a Kali VM |
| Linux with KVM | `terraform-libvirt/` | real VMs (libvirt) | a Kali VM |
| Any, no Terraform | `docker/docker-compose.yml` or `Vagrantfile` | containers / VirtualBox VMs | Kali WSL / Kali VM |

This repo's reference machine is **Windows 10 Home, WSL2 (Ubuntu-22.04 + Kali), Docker Desktop, Terraform 1.5.5** — so the **Docker-primary path is the default** below. Windows 10 Home has no Hyper-V Manager, so full Hyper-V VMs aren't available; Docker Desktop + WSL2 give a clean, isolated lab without them.

---

## Primary path — Terraform (docker provider) + Ansible

```
terraform/           # docker provider: MailHog + GoPhish on an internal network
ansible/             # Ansible: verify containers, wire the sending profile, install SET
  containers.yml     #   Docker path: verify MailHog/GoPhish from WSL (connection: local)
  set-wsl.yml        #   install + arm SET inside the Kali WSL distro
  site.yml           #   full-VM path: SSH-provision MailHog/GoPhish/SET on VMs
  roles/             #   common, mailhog, gophish, set
lab.sh               # one-command wrapper: up / down / status
docker/              # docker-compose.yml alternative (same containers, no Terraform)
terraform-libvirt/   # alternative: full VMs via Terraform + libvirt/KVM (Linux)
Vagrantfile          # alternative: full VirtualBox VMs provisioned by Ansible
```

### Prerequisites (reference machine: Win10 Home + WSL2)

Inside **WSL2 Ubuntu-22.04**:

```bash
# Docker Desktop: enable WSL integration for Ubuntu-22.04 (Settings > Resources > WSL).
docker version                      # confirm the daemon is reachable from WSL

# Terraform 1.5.5 is already installed; confirm:
terraform version

# Ansible (apt installs 2.10.x here) + the docker collection + python modules.
# Pin community.docker 2.7.14: newer releases require a newer Ansible.
sudo apt update && sudo apt install -y ansible python3-requests python3-docker
ansible-galaxy collection install community.docker:2.7.14
```

In the **Kali WSL distro** (for SET):

```bash
sudo apt update && sudo apt install -y ansible set   # set = setoolkit
```

### One command

From `environment/iac/` inside WSL2 Ubuntu:

```bash
./lab.sh up          # terraform apply (containers) + ansible verify
```

Then provision SET in Kali WSL:

```bash
wsl -d kali-linux
cd /mnt/c/.../environment/iac/ansible
ansible-playbook -i localhost, -c local set-wsl.yml --ask-become-pass
```

`./lab.sh status` prints the endpoints and container state; `./lab.sh down` tears it all down.

### What you get

| Service | URL (on the WSL host) | In-lab address |
|---|---|---|
| MailHog web inbox | http://127.0.0.1:8025 | 172.30.0.20:8025 |
| MailHog SMTP | 127.0.0.1:1025 | **172.30.0.20:1025** ← GoPhish sending-profile host |
| GoPhish admin | https://127.0.0.1:3333 | 172.30.0.10:3333 |
| GoPhish phishing server | http://127.0.0.1:8080 | 172.30.0.10:80 |
| SET | in Kali WSL, serves on :80 | reachable on the WSL host |

`ifq694-labnet` is created with `internal = true`, so MailHog and GoPhish have **no route to the internet** — MailHog is a true sink. Docker silently drops published ports on an internal network, so the lab containers publish **no ports of their own**. A small `alpine/socat` forwarder (`ifq694-access`) sits on a separate bridge `ifq694-hostaccess` (`172.31.0.0/24`) and also joins `ifq694-labnet` at `172.30.0.5`. It relays the four `127.0.0.1` ports above into the isolated network for browsing/screenshots. Only the forwarder is exposed to the host.

> GoPhish image tag is `0.12.1` (Docker Hub has no `v0.12.1` tag); the older `v0.9.0` and unpinned `latest` tags also exist.

### Verified on this machine (2026-11-25)

- `terraform apply`: MailHog `v1.0.1`, GoPhish `0.12.1`, `alpine/socat:latest`; `ifq694-labnet` `internal=true`; `ifq694-access` publishing `1025`, `8025`, `3333`, `8080` on `127.0.0.1`.
- `ansible-playbook containers.yml`: 8 tasks OK, 0 failed — including the MailHog smoke-test capture and the GoPhish `/api/users` probe (`/api/` returns 404 in 0.12.1).
- `setoolkit` in Kali WSL: package `8.0.3` (`Maverick`), main menu launches; Site Cloner fetched a benign local page and reached the harvester stage. Apache owns port `80` here, so stop it or change `WEB_PORT` in `/etc/setoolkit/set.config` before a live demo.
- Isolation proof: `wget` to `http://example.com` fails from both the MailHog and GoPhish containers, while the in-net MailHog API at `172.30.0.20:8025` responds.
- `terraform fmt -check -recursive` and `terraform validate` pass after the edits.

### After apply — finish in the GoPhish UI

1. Open https://127.0.0.1:3333, accept the self-signed cert, log in as `admin` (password = the Terraform `gophish_admin_password` var). **Change it.**
2. Create a **Sending Profile** with host `172.30.0.20:1025` (MailHog) and a fictional `From` on `@technosinc-fiction.lab`. A ready template is in `ansible/files/sending-profile-mailhog.json`. GoPhish 0.12.1 rejects a display-name form (`Name <addr>`) in the API's `from_address` — use the plain address.
3. Send a GoPhish test email and confirm it appears in MailHog (`:8025`). Screenshot both.

---

## VMware Workstation Pro path (full VMs)

If you'd rather run real VMs on **VMware Workstation Pro** (you have 17.0.0) on your isolated **VMnet2** network, use **`vmware/`** — `lab.ps1` full-clones your existing Kali and Ubuntu VMs into `D:\k8s\<vm>\`, sets one VMnet2 NIC per clone, and runs the **same Ansible roles** (Kali `.10` for SET, Ubuntu `.20` for GoPhish+MailHog) on `192.168.153.0/24`. Full steps, clone sources and the one-time guest setup are in [`vmware/README.md`](vmware/README.md). A Terraform-via-vmrest option is included there as an advanced alternative.

## Alternatives (documented, not the default here)

- **`docker/docker-compose.yml`** — identical containers without Terraform: `docker compose -f docker/docker-compose.yml up -d`.
- **`terraform-libvirt/`** — full VMs on a Linux/KVM host, then `ansible-playbook -i ../ansible/inventory.ini ../ansible/site.yml`.
- **`Vagrantfile`** — full VirtualBox VMs (`vagrant up`), provisioned by the same Ansible `site.yml`. Heavier; good if you specifically need separate VM targets.

### Why not plain Terraform for local VMs?

Terraform shines at cloud/declarative infra. For **local VMs** it needs a VM-capable provider (libvirt/KVM on Linux, or a community VirtualBox provider) — extra moving parts, and on Windows 10 Home there's no Hyper-V to back them. Hence the Docker provider is the clean local fit here, and Vagrant is the simplest route if you genuinely want full VMs.

---

## DevSecOps / CI

Changes to this IaC are linted and security-scanned by GitHub Actions ([`.github/workflows/iac.yml`](../../.github/workflows/iac.yml)): yaml/json lint, `ansible-lint`, Terraform `fmt`/`validate`/`tflint`, and **tfsec** + **checkov** on the Terraform. CI validates and scans only — `terraform apply` is a local action on the lab PC. Secrets stay out of git (`terraform.tfvars` is gitignored; use the `*.tfvars.example` templates). See [`docs/devsecops.md`](../../docs/devsecops.md).

## Isolation & ethics

- The lab network has **no internet/QUT route** during campaigns. Prove it (ping an external host and show it fails) and keep that screenshot as evidence.
- MailHog is the **only** SMTP relay; GoPhish relays through it; nothing is delivered to a real inbox.
- All people, addresses and the domain are **fictional**. Never clone a real login page for live use. Misuse may breach the *Cybercrime Act 2001*.
- These files **install and arm** the tools. Running a campaign is a separate, in-lab step under the phishing campaign runbook.
