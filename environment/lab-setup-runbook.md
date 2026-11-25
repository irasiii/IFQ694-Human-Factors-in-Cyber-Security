# Runbook: Lab setup (Task 1 — Environment setup, 10%)

> **Jira:** [IHFICS-2](https://por1.atlassian.net/browse/IHFICS-2) (epic) · stories [IHFICS-12](https://por1.atlassian.net/browse/IHFICS-12) · [IHFICS-13](https://por1.atlassian.net/browse/IHFICS-13) · [IHFICS-14](https://por1.atlassian.net/browse/IHFICS-14) · [IHFICS-15](https://por1.atlassian.net/browse/IHFICS-15) · [IHFICS-16](https://por1.atlassian.net/browse/IHFICS-16)
> **Report section:** A (Environment) · **Confluence:** *Runbooks → Runbook: lab setup*

This runbook is the step-by-step procedure for building the isolated phishing-and-incident-response lab for IFQ694 Assignment 3. Follow it top to bottom to build the lab, verify it, and collect the evidence that earns the 10% setup marks. Record the *results* of each step (IPs, versions, screenshots) in the Confluence **Lab setup** record page and the repo's `environment/` folder — this runbook is the *how*, that page is the *what you got*.

> ⚠️ **Ethics & safety — read before you start.** Every step runs **only** inside an isolated lab with no route to the internet or the QUT network. All people, email addresses, domains and organisations are **fictional**. Never send a phishing email to a real address or clone a real login page for live use. Misuse of these techniques may breach the *Cybercrime Act 2001*. Build and arm the tools now; the actual campaigns are run under the [phishing campaign runbook](https://por1.atlassian.net/wiki/spaces/IHFICS/pages/14221525).

---

## 0. What "done" looks like

The marker for Task 1 expects to see, in report section A:

- A lab **isolated** from outside networks (host-only or internal only), with proof of isolation.
- **MailHog** reachable from the attacker and the target VMs (SMTP `1025`, web UI `8025`).
- **GoPhish** running (admin UI `3333`) and **relaying mail through MailHog**, proven by a test email landing in MailHog.
- **SET** (setoolkit) working on Kali and able to host a cloned page on the lab network only.
- A **network diagram** showing VMs, IPs and how the three tools integrate.
- A **dashboard screenshot of each tool**, plus a tool-versions table and configuration notes.

**For High Distinction:** advanced networking (VLAN segmentation, a custom DNS server resolving the fictional domain), complete and repeatable documentation, and verified screenshots with annotations.

Tick these off as you go:

- [ ] Isolated network created; isolation proven (failed ping/curl to an external host)
- [ ] All VMs attached to the isolated network with static IPs recorded
- [ ] MailHog installed; UI loads on `8025` from a target VM
- [ ] GoPhish installed; admin password changed; sending profile → MailHog:`1025`
- [ ] GoPhish test email received in MailHog
- [ ] SET installed; version recorded; menu loads; can host a page on the lab network
- [ ] (HD) VLANs and/or custom DNS for the fictional domain
- [ ] Snapshot of every VM in its clean, working state
- [ ] Network diagram drawn (VMs, IPs, tool integration)
- [ ] Dashboard screenshot captured for MailHog, GoPhish and SET
- [ ] Tool-versions table completed; section A write-up drafted

---

## 1. Prerequisites (host machine)

| Item | Minimum | Comfortable |
|---|---|---|
| Host RAM | 8 GB | 16 GB+ |
| Free disk | 60 GB | 120 GB+ |
| CPU | 4 cores with virtualisation (VT-x/AMD-V) enabled in BIOS | 6–8 cores |
| Hypervisor | VirtualBox 7.x **or** VMware Workstation/Fusion 17.x | either |

Download the installation media **once, on the host, before you isolate the lab** (the VMs will have no internet afterwards):

- **Kali Linux** installer ISO or the pre-built VirtualBox/VMware image — `https://www.kali.org/get-kali/`
- One **target OS** image. Pick based on your scenario:
  - *Ubuntu Desktop 22.04/24.04* — easy, lightweight, good browser + mail client (Thunderbird).
  - *Windows 10/11 Enterprise Evaluation* — most realistic "office workstation"; heavier.
- (Optional, Docker route) Docker Desktop / Docker Engine inside a services VM.

> **Tip:** take a snapshot named `clean-install` immediately after each OS finishes installing and updates are done, *before* you cut off the network. If you break something later you can roll back without re-downloading anything.

---

## 2. Choose a layout

Three layouts all satisfy the rubric. Pick one and record which you used.

### Option A — Multi-VM (recommended, most realistic)

Separate VMs on one isolated network. Closest to a real environment and the easiest to screenshot convincingly.

| VM | Role | OS | Runs |
|---|---|---|---|
| `kali` | Attacker | Kali Linux | GoPhish, SET |
| `mail` | Mail/services | Ubuntu Server | MailHog (optionally GoPhish) |
| `target-1` | Victim workstation | Ubuntu Desktop / Windows | Browser, mail client |

You may collapse `mail` onto `kali` to save RAM (run MailHog and GoPhish on Kali). If you do, say so in the diagram — the marker just needs MailHog reachable from attacker and targets.

### Option B — Two-VM minimum

The assignment's floor is "≥2 VMs: a Kali attacker plus at least one target." Run MailHog + GoPhish + SET all on Kali, and keep one target VM. Lighter on RAM; the network diagram is simpler but still valid.

### Option C — Docker-based services

Run MailHog and GoPhish as containers on a single Ubuntu "services" VM, with Kali as attacker and one target. This is fast to stand up and tear down and gives clean, reproducible config (good for the HD "repeatable documentation" criterion). SET still runs natively on Kali. A ready-to-use `docker-compose.yml` is in [Appendix B](#appendix-b--docker-compose-for-mailhog--gophish).

> **Decision to record:** which option, and why. One or two sentences in the Lab setup page is enough.

---

## 2A. Build it with one command (Terraform + Ansible) — recommended

You can stand the whole lab up reproducibly with infrastructure-as-code instead of clicking through the hypervisor. The full, working config is in [`environment/iac/`](iac/) — read [`iac/README.md`](iac/README.md) for the exact commands. This is the recommended path: it is repeatable, self-documenting, and directly supports the HD "complete, repeatable documentation" criterion.

**The stack:** **Terraform** creates the isolated infrastructure; **Ansible** installs and configures MailHog, GoPhish and SET.

**Tailored to this team's PC** (Windows 10 Home, WSL2 with Ubuntu-22.04 + Kali, Docker Desktop, Terraform 1.5.5): Windows 10 Home has **no Hyper-V**, so instead of full VMs the primary build uses the **Terraform Docker provider** to run MailHog and GoPhish as containers on an **internal-only** Docker network (no internet route — MailHog stays a true sink), and **SET runs natively in the Kali WSL distro**. The Terraform Docker provider works with Terraform 1.5.5.

```bash
# In WSL2 Ubuntu, from environment/iac/
./lab.sh up         # terraform apply (containers) + ansible verify (MailHog capture, GoPhish up)
./lab.sh status     # endpoints + container state
./lab.sh down       # tear down

# Then, in the Kali WSL distro, arm SET:
ansible-playbook -i localhost, -c local ansible/set-wsl.yml --ask-become-pass
```

Prerequisites, per-OS notes and the endpoint table (MailHog `:8025`, GoPhish `:3333`, phish server `:8080`) are in [`iac/README.md`](iac/README.md). After `apply`, finish the GoPhish sending profile in the UI (host `172.30.0.20:1025` → MailHog) — the template is in `iac/ansible/files/sending-profile-mailhog.json`.

**Built result on this machine (2026-11-25).** The Docker-primary path was applied successfully. MailHog `v1.0.1` (`172.30.0.20`) and GoPhish `0.12.1` (`172.30.0.10`) run on the internal-only `ifq694-labnet` (`172.30.0.0/24`, `internal=true`); they publish **no ports** of their own. Because Docker drops published ports on internal networks, an `alpine/socat` forwarder `ifq694-access` (`172.30.0.5` on labnet, `172.31.0.2` on the separate `ifq694-hostaccess` bridge) exposes the dashboards on `127.0.0.1:8025`, `:3333`, `:8080` and SMTP on `127.0.0.1:1025`. The Ansible verify play passed (8 tasks, 0 failures, MailHog captured the smoke-test email). SET in the Kali WSL distro is package version `8.0.3` (`Maverick`); its menu launches, and the Site Cloner successfully fetched a benign local test page and reached the harvester listener stage. On this distro Apache already owns port `80`, so stop Apache or set `WEB_PORT` in `/etc/setoolkit/set.config` before a live clone demo. Isolation was proven from inside the lab containers: reaching `http://example.com` fails, while the in-net MailHog API responds. Note the GoPhish Docker tag is `0.12.1` — there is no `v0.12.1` tag on Docker Hub.

**Documented alternatives** (in the same folder): `docker/docker-compose.yml` (same containers without Terraform), `terraform-libvirt/` (full VMs via Terraform + libvirt/KVM on a Linux host), and a `Vagrantfile` (full VirtualBox VMs provisioned by the same Ansible). Use a full-VM path if you specifically need separate VM targets; the manual sections below (§3–§9) still apply and explain what the IaC is doing under the hood.

> Whichever path you choose, the isolation, verification and evidence steps (§3, §10) are the same — the marker needs the proof-of-isolation and the dashboard screenshots regardless of how the lab was built.

---

## 2B. Full-VM build on VMware Workstation Pro (VMnet2)

If you prefer real VMs over containers, this path builds the lab on **VMware Workstation Pro 17** using your isolated **VMnet2** network and configures it with the same Ansible roles. Config and scripts are in [`environment/iac/vmware/`](iac/vmware/) ([`vmware/README.md`](iac/vmware/README.md)).

**Confirmed setup for this team's PC:** VMware Workstation Pro 17.0.0; `vmrun.exe` at `C:\development\software\VMware\VMware Workstation\vmrun.exe` (not on PATH, so the scripts use the full path); isolated network **VMnet2 = 192.168.153.0/24** (host-only, **NAT off**); full clones under **D:\k8s\<vm>\** with each VM's VMX and disks in the same folder; Ansible in WSL (`Ubuntu-22.04`). A host check still displays `DHCP=true` from VMware's cached network database, but the VMnet2 DHCP config block is commented out, the `VMnetDHCP` service is Stopped/Disabled and there is no DHCP listener on `192.168.153.1`; the guests use static IPs regardless. If your marker wants the GUI flag cleared too, use Virtual Network Editor - never enable NAT.

**Topology:** `kali` (SET) at `192.168.153.10`; `ubuntu` (GoPhish + MailHog, doubles as the victim workstation) at `192.168.153.20`. No NAT on VMnet2 → no internet route → MailHog stays a true sink.

**Clone sources:** Kali from `C:\Kali-zSecurity\Kali 2024 x64 Customized by zSecurity v1.0.15.vmx`; Ubuntu from `F:\QUT\vm\ubuntu-20\Ubuntu 64-bit.vmx`. The VMs in `E:\IFQ507` are VirtualBox machines, not VMware VMs, so they are left untouched.

**Verified on 25 Nov 2026:** both static guest IPs are configured; each VM has one `custom → VMnet2` NIC with no default route; Kali ↔ Ubuntu and host ↔ VM pings succeed; `8.8.8.8` and `https://example.com` fail from inside the guests. Host DHCP/NAT services are Stopped/Disabled. Full command transcript: [`20261125-1435_vmware-network-isolation.png`](20261125-1435_vmware-network-isolation.png) / [`.txt`](20261125-1435_vmware-network-isolation.txt).

**Provisioning completed on 25 Nov 2026:** the shared Ansible playbook ran against `inventory.vmware.ini` with no failures (`site.yml`; `ubuntu` = services, `kali` = attacker). MailHog `v1.0.1` and GoPhish `0.12.1` are running on `192.168.153.20` (SMTP `1025`, MailHog UI `8025`, GoPhish admin `https://192.168.153.20:3333`, phish server `:80`); Kali's Apache/SET web server answers on `192.168.153.10:80`. The GoPhish admin connection uses a lab-only self-signed certificate generated by the role at `/opt/gophish/gophish_admin.crt` / `.key`, so the browser warning is expected. A sending profile named `MailHog (VMnet2 lab)` targets `192.168.153.20:1025`; its test email landed in MailHog. Isolation was re-checked **after** the services started: both guests still have no default route, lab pings succeed, and external ping/curl fail. Evidence: [`20261125-2024_vmware-services-verification.txt`](20261125-2024_vmware-services-verification.txt), [`20261125-2031_vmware-services-followup.txt`](20261125-2031_vmware-services-followup.txt), [`20261125-2031_vmware-mailhog-inbox.png`](20261125-2031_vmware-mailhog-inbox.png), [`20261125-2031_vmware-set-web-server.png`](20261125-2031_vmware-set-web-server.png).

### One-time setup

1. **Virtual Network Editor** → confirm **VMnet2** is host-only, `192.168.153.0/24`, **NAT disabled**. Disable DHCP here if required, but never enable NAT. Also ensure `VMAuthdService` (VMware Authorization Service) is not disabled; if it is, run this once in an elevated PowerShell: `Set-Service VMAuthdService -StartupType Manual; Start-Service VMAuthdService`. `VMnetDHCP` and `VMware NAT Service` can stay disabled. If `vmrun` says "VMware Tools are not running", check with `vmrun -T ws checkToolsState <vmx>`; a soft reset needs Tools, so use `vmrun -T ws reset <vmx> hard` instead and set the guest IPs from the console if needed.
2. From `environment\iac\vmware`, run `.\lab.ps1 clone` then `.\lab.ps1 prepare`. Full clones land in `D:\k8s\kali\kali.vmx` and `D:\k8s\ubuntu\ubuntu.vmx`, with their VMDKs beside them. `prepare` strips inherited adapters/shares and sets one VMnet2 NIC per clone with a fixed MAC.
3. In each guest: set the static IP (§3 snippets), with no gateway (VMnet2 has no internet route).
4. Install/enable `openssh-server` and add your WSL public key (`~/.ssh/id_rsa.pub`) to the guest's `~/.ssh/authorized_keys`.
5. Prove isolation (`ping 8.8.8.8` fails, `ping 192.168.153.20` works) and screenshot it.
6. Snapshot each VM as `clean-lab-ready`.

### One command

```powershell
# PowerShell, from environment\iac\vmware
.\lab.ps1 clone      # full-clone both source VMs into D:\k8s\<vm>\
.\lab.ps1 prepare    # one VMnet2 NIC per clone; strip inherited shares
.\lab.ps1 up         # prepare, start both VMs, wait for SSH, run Ansible in WSL
.\lab.ps1 snapshot   # snapshot both as clean-lab-ready
.\lab.ps1 status     # list running VMs
.\lab.ps1 down
```

`lab.ps1 up` starts the VMs and then runs the shared Ansible (`inventory.vmware.ini` → `site.yml`): `ubuntu` gets MailHog + GoPhish (sending profile → `192.168.153.20:1025`), `kali` gets SET. You can also drive it from WSL with `./lab.sh up`. A Terraform-via-vmrest option is in `vmware/terraform-vmrest/` for a declarative VM lifecycle, but the vmrun scripts are simpler and sufficient.

> **Binaries & isolation:** the Docker/Vagrant path still downloads binaries from GitHub while it has a build-time link. The VMware path stays isolated the whole time: `group_vars/vmware.yml` sets `use_staged_binaries: true`, so the roles copy the verified binaries from `ansible/files/` (`MailHog_linux_amd64`, SHA-256 `E2ED634DED49929F089B20045581955ED217672078FD86082DD7A6C67C5D09C7`; `gophish-v0.12.1-linux-64bit.zip`, SHA-256 `44F598C1EEB72C3B08FA73D57049022D96CEA2872283B87A73D21AF78A2C6D47`). The default remains `false` in `group_vars/all.yml`, so the Docker solution is unchanged.

> **Ansible access:** generate a key in WSL (`ssh-keygen -t rsa -b 3072`) and add the public key to each guest's `~/.ssh/authorized_keys`. The inventory uses `irasras` on Ubuntu and `kali` on Kali. For this isolated lab only, a lab-scoped `/etc/sudoers.d/ifq694-ansible` grants passwordless sudo to those users so Ansible can run non-interactively; no guest password is stored in the repo.

> **Ubuntu firewall:** UFW was already active on the Ubuntu clone with a default DROP input policy. Allow the lab subnet before verifying: `sudo ufw allow from 192.168.153.0/24 to any port 80 proto tcp` (plus `22`, `1025`, `3333`, `8025`, `8080` as needed). Without the port-80 rule, Ubuntu cannot reach the GoPhish/SET listener on Kali or the phish server times out.

The manual steps below (§3–§9) explain what the Ansible roles are doing on each VM.

---

## 3. Design the isolated network

### Why isolation matters

- **Legal / ethical.** Phishing tooling, credential harvesting and a cloned portal are only lawful here because nothing can reach a real person or system. An accidental route to the internet or the QUT network could send a lure to a real inbox or expose the harvester — a potential *Cybercrime Act 2001* breach and an academic-integrity breach.
- **Containment of mail.** MailHog is a *catch-all* SMTP sink: it accepts every message and never delivers onward. That only holds if GoPhish cannot find a real SMTP server. On an isolated network there is no escape path, so every email is captured for evidence instead of being delivered.
- **Clean evidence.** With no outside traffic, your Nmap scans, MailHog captures and GoPhish metrics show only lab hosts — no noise, no accidental scanning of third parties.
- **Reproducibility.** A closed network behaves the same every run, which is what the marker wants to see in the demo.

### Network modes

Use a network with **no NAT and no bridged adapter**:

- **VirtualBox:** *Internal Network* (e.g. name `ifq694lab`) — fully isolated, VMs see each other only. *Host-only* also works and lets the host reach the VMs (handy for screenshots) while still blocking the internet.
- **VMware:** a custom *host-only* network (e.g. `VMnet10`) with its DHCP **and NAT disabled**.

> Do **not** leave a second NAT adapter "just for updates" attached while campaigns run. Update first, then detach it. Proof-of-isolation is part of the marks.

### IP plan

No DHCP → assign static IPs so addresses are stable across reboots and match your diagram. Suggested `192.168.56.0/24` (VirtualBox host-only default range) or any private block:

| Host | IP | Notes |
|---|---|---|
| Host (host-only only) | `192.168.56.1` | gateway/host side; absent on pure Internal Network |
| `kali` | `192.168.56.10` | attacker; GoPhish + SET |
| `mail` | `192.168.56.20` | MailHog (omit if MailHog is on Kali) |
| `target-1` | `192.168.56.30` | victim workstation |
| (HD) `dns` | `192.168.56.2` | custom DNS for the fictional domain |

Set a static address on Linux (example for `kali`, adjust interface name from `ip a`):

```bash
# Temporary (lost on reboot) — quick to test
sudo ip addr add 192.168.56.10/24 dev eth0
sudo ip link set eth0 up

# Persistent on Debian/Kali via /etc/network/interfaces.d/lab
sudo tee /etc/network/interfaces.d/lab >/dev/null <<'EOF'
auto eth0
iface eth0 inet static
    address 192.168.56.10
    netmask 255.255.255.0
EOF
sudo systemctl restart networking
```

On Ubuntu with netplan, create `/etc/netplan/60-lab.yaml`:

```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: no
      addresses: [192.168.56.30/24]
```

Then `sudo netplan apply`. (Use the real interface name — `ens33`, `enp0s3`, etc.)

### Prove isolation (keep the output as evidence)

From each VM, confirm you can reach lab hosts but **not** the outside world:

```bash
ping -c2 192.168.56.20        # expect success  (lab host reachable)
ping -c2 8.8.8.8              # expect 100% loss (no internet)
curl -m5 https://example.com  # expect timeout / could not resolve
```

Screenshot the two failures side by side with a lab success — this is your "proof of isolation" evidence item.

---

## 4. Build the VMs

For each VM:

1. Create the VM in the hypervisor, attach the install ISO, size RAM/disk per the table in §1.
2. Install the OS, create a local user, fully update **while still online**.
3. Install the role tools (next sections).
4. Detach the installer and any NAT/bridged adapter; attach **only** the isolated network adapter.
5. Set the static IP (§3) and run the isolation check.
6. Snapshot as `clean-lab-ready`.

Record for each VM: hostname, role, OS + version, IP, network mode, services. (The Lab setup page has the table ready to fill.)

---

## 5. Install and configure MailHog  ·  [IHFICS-13](https://por1.atlassian.net/browse/IHFICS-13)

MailHog is the **only permitted SMTP relay**. It listens for SMTP on **1025** and serves a web inbox on **8025**. It captures every message; nothing is delivered outward.

### 5a. Native binary (Linux — Kali or the `mail` VM)

```bash
# Download on the host BEFORE isolating, or from a still-online VM, then copy in.
# Linux amd64 binary (GitHub release):
wget -O MailHog https://github.com/mailhog/MailHog/releases/download/v1.0.1/MailHog_linux_amd64
chmod +x MailHog
sudo mv MailHog /usr/local/bin/MailHog

# Bind to the lab interface so attacker and targets can reach it.
MailHog \
  -smtp-bind-addr 0.0.0.0:1025 \
  -ui-bind-addr   0.0.0.0:8025 \
  -api-bind-addr  0.0.0.0:8025
```

Run it as a service so it survives reboots and demo nerves:

```bash
sudo tee /etc/systemd/system/mailhog.service >/dev/null <<'EOF'
[Unit]
Description=MailHog
After=network.target

[Service]
ExecStart=/usr/local/bin/MailHog -smtp-bind-addr 0.0.0.0:1025 -ui-bind-addr 0.0.0.0:8025 -api-bind-addr 0.0.0.0:8025
Restart=always

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now mailhog
sudo systemctl status mailhog --no-pager
```

### 5b. Docker (alternative)

```bash
docker run -d --name mailhog -p 1025:1025 -p 8025:8025 mailhog/mailhog:v1.0.1
```

### 5c. Verify

- From the **target VM**, browse to `http://192.168.56.20:8025` — the MailHog inbox should load.
- From any VM, send a test message straight to the SMTP port:

```bash
swaks --server 192.168.56.20 --port 1025 \
      --from test@technosinc-fiction.lab \
      --to alice@technosinc-fiction.lab \
      --header "Subject: MailHog smoke test" \
      --body "If you can read this in MailHog, SMTP capture works."
# No swaks? Use Python's smtplib (Appendix A).
```

The message appears in the MailHog UI. **Screenshot the dashboard** showing the test message (evidence item: MailHog dashboard).

> Use a sender/recipient on your **fictional domain** (e.g. `@technosinc-fiction.lab`) from the very first test, so the whole lab is consistent with the organisation you designed in recon (Task 2).

---

## 6. Install GoPhish and relay through MailHog  ·  [IHFICS-14](https://por1.atlassian.net/browse/IHFICS-14)

GoPhish drives the campaigns, templates, landing pages and metrics. Admin UI on **3333**; the phishing site it serves listens on **80** (or another port you choose). Its sending profile must point at **MailHog**, not any real mail server.

### 6a. Install (Linux)

```bash
# Download the release zip on the host before isolating, then copy in.
wget https://github.com/gophish/gophish/releases/download/v0.12.1/gophish-v0.12.1-linux-64bit.zip
unzip gophish-v0.12.1-linux-64bit.zip -d gophish
cd gophish
chmod +x gophish
```

Edit `config.json` so the admin UI is reachable from the host/lab and the phishing server is on the lab interface:

```json
{
  "admin_server": {
    "listen_url": "0.0.0.0:3333",
    "use_tls": true,
    "cert_path": "gophish_admin.crt",
    "key_path": "gophish_admin.key"
  },
  "phish_server": {
    "listen_url": "0.0.0.0:80",
    "use_tls": false,
    "cert_path": "example.crt",
    "key_path": "example.key"
  }
}
```

Start it, then read the **one-time generated admin password** from the first-run output:

```bash
sudo ./gophish
# Look for a line like:  Please login with the username admin and the password <RANDOM>
```

Log in at `https://192.168.56.10:3333`, accept the self-signed cert warning, and **change the admin password immediately** (Account Settings). Record that you changed it (don't store the real password in the repo).

### 6b. Point the sending profile at MailHog

In GoPhish → **Sending Profiles → New Profile**:

| Field | Value |
|---|---|
| Name | `MailHog (lab)` |
| SMTP From | `IT Service Desk <helpdesk@technosinc-fiction.lab>` (fictional) |
| Host | `192.168.56.20:1025` (MailHog SMTP; use `127.0.0.1:1025` if MailHog is on Kali) |
| Username / Password | leave blank (MailHog needs no auth) |
| Ignore Certificate Errors | ✔ |

Click **Send Test Email** to a fictional address. Then open MailHog (`:8025`) — the test message must appear there. That proves the relay path **GoPhish → MailHog**.

### 6c. Verify

- **Screenshot** the GoPhish dashboard (evidence item: GoPhish dashboard).
- **Screenshot** the sending profile config.
- **Screenshot** the GoPhish test email sitting in the MailHog inbox (evidence item: GoPhish test email received in MailHog).

> **Port clash warning:** GoPhish's phishing server and SET's web server both want port **80**. Don't run both listeners on `:80` at once. Give GoPhish another port (e.g. `8080`) if you'll demo SET's cloned site on `:80`, or stop one while the other serves.

---

## 7. Install and verify SET (setoolkit)  ·  [IHFICS-15](https://por1.atlassian.net/browse/IHFICS-15)

SET is used in Task 3 to clone an internal portal for credential harvesting. For Task 1 you only need it **installed, versioned, and confirmed able to host a page on the lab network**.

### 7a. Install (Kali)

SET ships with Kali. If missing or to update:

```bash
sudo apt update && sudo apt install -y set        # Kali package
# or from source:
sudo git clone https://github.com/trustedsec/social-engineer-toolkit.git /opt/setoolkit
cd /opt/setoolkit && sudo pip3 install -r requirements.txt && sudo python3 setup.py install
setoolkit --version 2>/dev/null || true
```

Record the version (the banner prints it on launch).

### 7b. Verify it launches and can host

```bash
sudo setoolkit
# 1) Social-Engineering Attacks
#   2) Website Attack Vectors
#     3) Credential Harvester Attack Method
#       2) Site Cloner
# When prompted:
#   IP address for the POST back  -> 192.168.56.10  (Kali's lab IP)
#   URL to clone                  -> a page you CONTROL in the lab, or a benign test page
```

> For the Task 1 verification, clone a **harmless local test page** (e.g. a static page you host) just to confirm SET serves on the lab interface. The *real* cloned internal portal for credential harvesting is built later under the phishing runbook, against your fictional organisation only — never a real login page.

- Confirm the cloned page loads from the **target VM** at `http://192.168.56.10/`.
- **Screenshot** the SET menu and the hosted page (evidence item: SET menu + hosted page).
- Press Ctrl-C to stop SET's listener when done so it frees port 80.

---

## 8. (High Distinction) Advanced networking

Two additions lift this from a working lab to an HD lab. Record whichever you do.

### 8a. Custom DNS for the fictional domain

So that `mail.technosinc-fiction.lab`, `portal.technosinc-fiction.lab` etc. resolve inside the lab (more convincing lures, cleaner URLs). Stand up `dnsmasq` on a small VM or on Kali:

```bash
sudo apt install -y dnsmasq
sudo tee /etc/dnsmasq.d/lab.conf >/dev/null <<'EOF'
# Resolve the fictional domain to lab hosts
address=/mail.technosinc-fiction.lab/192.168.56.20
address=/portal.technosinc-fiction.lab/192.168.56.10
address=/technosinc-fiction.lab/192.168.56.10
# Do not forward anything upstream — isolated lab
no-resolv
EOF
sudo systemctl restart dnsmasq
```

Point each VM's resolver at the DNS host (`192.168.56.2` or wherever dnsmasq runs), e.g. set `nameserver 192.168.56.2` in `/etc/resolv.conf` or via netplan. Verify with `dig portal.technosinc-fiction.lab` or `nslookup`.

### 8b. VLAN segmentation

Separate the "corporate" subnet (targets) from a "DMZ" (attacker-facing services) using tagged VLANs on the hypervisor's virtual switch, with routing controlled by a small firewall VM (e.g. pfSense) that still has **no** outside route. Document the VLAN IDs, subnets and allowed flows in the diagram. This demonstrates the "advanced networking" HD criterion explicitly.

---

## 9. Snapshot, diagram and document

1. **Snapshot** every VM in its clean, working, armed state (`clean-lab-ready`). You will roll back to this between campaigns so each run starts identical.
2. **Draw the network diagram** — VMs, roles, IPs, the isolated network, and how the tools integrate (GoPhish → MailHog for mail; SET hosting the cloned portal; targets browsing to GoPhish/SET). Save it to `environment/diagrams/`. draw.io/diagrams.net exports a clean PNG; keep the source file too.
3. **Fill the tool-versions table** (hypervisor, Kali, MailHog, GoPhish, SET, target OS) and the config notes on the Lab setup page.
4. **Draft report section A** from the record page: topology diagram, tool versions, configuration notes, and the verified dashboard screenshots.

### Suggested diagram content

```
            ┌──────────────────────── isolated network  192.168.56.0/24 ────────────────────────┐
            │  (host-only / internal — NO internet, NO QUT network)                              │
            │                                                                                    │
   ┌────────┴────────┐        ┌──────────────────┐        ┌───────────────────────┐             │
   │ kali .10        │  SMTP  │ mail .20         │        │ target-1 .30          │             │
   │ GoPhish :3333   │──1025─▶│ MailHog          │        │ Ubuntu/Windows        │             │
   │ GoPhish phish:80│        │  :1025 SMTP      │◀─8025──│ browser + mail client │             │
   │ SET  :80 (clone)│◀───────│  :8025 web inbox │  HTTP  │ opens lures, submits  │             │
   └─────────────────┘  HTTP  └──────────────────┘◀──80───│ creds to SET/GoPhish  │             │
            ▲  targets browse to GoPhish landing / SET cloned portal on :80         │             │
            └────────────────────────────────────────────────────────────────────────────────────┘
   (HD) dns .2  dnsmasq → *.technosinc-fiction.lab      (HD) VLANs: corp vs DMZ via pfSense
```

Replace names/IPs/domain with your own fictional organisation's.

---

## 10. Evidence checklist → rubric mapping

Capture each item, name it per the repo convention `YYYYMMDD-HHMM_tool_what.png`, annotate it, and store it in `environment/` (diagrams in `environment/diagrams/`). This table is what the marker checks section A against.

| Evidence item | File (example) | Rubric element it proves |
|---|---|---|
| Proof of isolation (lab ping OK, internet ping fails) | `20261203-0900_network_isolation-proof.png` | Lab isolated from outside networks |
| Network topology diagram (VMs, IPs, tool integration) | `environment/diagrams/topology.png` | Network diagram requirement |
| MailHog dashboard with a captured test message | `20261203-0910_mailhog_dashboard.png` | MailHog reachable + working |
| GoPhish dashboard | `20261203-0920_gophish_dashboard.png` | GoPhish running |
| GoPhish sending profile → MailHog | `20261203-0922_gophish_sending-profile.png` | GoPhish relays through MailHog |
| GoPhish test email received in MailHog | `20261203-0925_mailhog_gophish-testmail.png` | Relay path proven |
| SET menu + cloned page served on lab network | `20261203-0940_set_menu-and-clone.png` | SET working |
| Tool-versions table | on the Lab setup page / section A | Documentation completeness |
| (HD) DNS resolution of fictional domain | `20261203-0950_dns_dig-portal.png` | Advanced networking (custom DNS) |
| (HD) VLAN/segmentation diagram or config | `environment/diagrams/vlan.png` | Advanced networking (VLANs) |

### Captured on this machine (2026-11-25)

| File | What it shows |
|---|---|
| `20261125-0905_gophish_dashboard.png` | GoPhish 0.12.1 admin dashboard after first-login password reset |
| `20261125-0907_gophish_sending-profile.png` | Sending profile `MailHog (lab)` pointing at `172.30.0.20:1025` |
| `20261125-0907_mailhog_dashboard.png` | MailHog inbox with the Ansible smoke tests and the GoPhish test email |
| `20261125-0907_mailhog_gophish-testmail.png` | GoPhish test message opened in MailHog — relay path proven |
| `20261125-0918_set_menu.png` | SET 8.0.3 main menu in Kali WSL (terminal output) |
| `20261125-0918_set_cloned-page.png` | SET-cloned fictional staff portal served from the lab host |
| `20261125-0920_network_isolation-proof.png` | `internal=true`, in-net MailHog reachable, `NO_EGRESS` from both lab containers |
| `environment/diagrams/topology.png` (source `topology.svg`) | Containers, IPs, networks, tool integration and blocked internet route |
| `20261125-1435_vmware-network-isolation.png` / `.txt` | VMware full-VM path: VMnet2 topology and failed external ping/curl from both guests |
| `20261125-2024_vmware-services-verification.txt` | Post-Ansible service listeners, lab reachability, and no default route on either VMware guest |
| `20261125-2031_vmware-mailhog-inbox.png` | VMware MailHog inbox with two captured messages (GoPhish test + provisioning smoke test) |
| `20261125-2031_vmware-set-web-server.png` | Kali VMware guest serving the SET/Apache web root on `192.168.153.10` |
| `20261125-2031_vmware-services-followup.txt` | UFW port-80 fix, GoPhish sending profile creation, and test email relay result |

> GoPhish 0.12.1 forces a password reset on first login and rejects API `from_address` values in `Name <addr>` form — use the plain fictional address in the template. The SET clone demo needed port `80` free; on this host WSL localhost forwarding made Ubuntu-WSL Apache own that port, so Apache was stopped briefly and restarted after capture.

---

## 10A. DevSecOps — manage the lab as code

The lab is defined as code, version-controlled, and **linted + security-scanned in CI** before anyone applies it. `terraform apply` (and `./lab.sh up`) stays a **local action on the lab PC** — the pipeline never deploys anything.

- **Pipeline:** [`.github/workflows/iac.yml`](../.github/workflows/iac.yml) runs on changes under `environment/iac/**`: `yamllint` + JSON validation + `ansible-lint`, then Terraform `fmt`/`validate` + `tflint` across all three TF stacks, then **tfsec** and **checkov** security scans.
- **Secrets:** no real secrets in the repo. Terraform values come from a gitignored `terraform.tfvars` (each stack has a `terraform.tfvars.example`); `.gitignore` blocks state, `.tfvars`, keys and `.env`. CI needs none; if it ever does, use GitHub Encrypted Secrets.
- **Flow:** branch `IHFICS-<n>` → PR → green pipeline → review/merge → a teammate runs `terraform apply` / `./lab.sh up` locally on the isolated network.
- **Why it earns marks:** reproducible, documented-as-code setup supports the HD "complete, repeatable documentation" criterion; peer review + shift-left scanning are human-factors controls worth a line in the reflection; a green run is good appendix evidence.

Full detail: [`docs/devsecops.md`](../docs/devsecops.md).

---

## 11. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Target can't reach MailHog UI | MailHog bound to `127.0.0.1` | Start with `-ui-bind-addr 0.0.0.0:8025`; check host firewall |
| GoPhish test email never reaches MailHog | Sending profile host wrong, or firewall | Host must be `MAIL_IP:1025`; confirm `nc -vz MAIL_IP 1025` |
| GoPhish won't start | Port `3333`/`80` already in use | Stop the other listener, or change ports in `config.json` |
| SET and GoPhish both fail on port 80 | Both want `:80` | Run one at a time, or move GoPhish phish server to `:8080` |
| VMs can't see each other | Different network segments / wrong adapter | All on the same Internal/host-only network; recheck static IPs/subnet |
| Docker dashboards not reachable on `127.0.0.1` | Ports published on an `internal=true` network are silently dropped by Docker | Keep lab containers unpublished on `ifq694-labnet`; use the `ifq694-access` socat forwarder on the separate bridge (see §2A) |
| Terraform apply fails on `gophish/gophish:v0.12.1` | That tag does not exist on Docker Hub | Use `0.12.1` (no `v`) — the Terraform default is corrected |
| Isolation check still reaches internet | Stray NAT/bridged adapter attached | Remove it; keep only the isolated adapter |
| Self-signed cert warning on GoPhish admin | Expected (lab TLS; VMware role generates the cert) | Accept the warning; it's the admin UI only |
| Ubuntu → Kali :80 times out on VMware | UFW default DROP with no port-80 allow rule | `sudo ufw allow from 192.168.153.0/24 to any port 80 proto tcp`, then `sudo ufw reload` |
| Ansible cannot download binaries in VMware guests | VMnet2 has no egress | Use `group_vars/vmware.yml` with `use_staged_binaries: true` and the verified files in `ansible/files/` |
| Changes lost after reboot | Static IP / service not persisted | Use the systemd unit (§5) and persistent network config (§3) |

---

## 12. Teardown

When the assignment is submitted and marked:

1. Export the final evidence from the VMs into the repo (it should already be there).
2. Power off and, if required by the unit, delete the VMs and the isolated network.
3. Keep the diagrams, config notes and `config.json` (with no real secrets) in the repo so the build is reproducible.

---

## Appendix A — send a test email without swaks

```python
# python3 send_test.py  — sends one message to MailHog
import smtplib
from email.message import EmailMessage

msg = EmailMessage()
msg["From"] = "helpdesk@technosinc-fiction.lab"   # fictional
msg["To"] = "alice@technosinc-fiction.lab"        # fictional
msg["Subject"] = "MailHog smoke test"
msg.set_content("If you can read this in MailHog, SMTP capture works.")

with smtplib.SMTP("192.168.56.20", 1025) as s:    # MailHog SMTP
    s.send_message(msg)
print("sent")
```

## Appendix B — the IaC files

The infrastructure-as-code build (see §2A) lives in [`environment/iac/`](iac/):

- `terraform/` — Terraform **Docker provider** config: MailHog + GoPhish on an internal-only network (primary path for Win10 Home + WSL2 + Docker Desktop).
- `ansible/` — `containers.yml` (verify MailHog capture + GoPhish, Docker path), `set-wsl.yml` (arm SET in Kali WSL), `site.yml` + `roles/` (full-VM path), `group_vars/vmware.yml` (VMnet2-only overrides), verified staged binaries in `files/`, and the sending-profile templates (`sending-profile-mailhog.json` for Docker, `sending-profile-mailhog.vmware.json` for VMware).
- `vmware/` — `lab.ps1` / `lab.sh` and the full-VM build guide ([`vmware/README.md`](iac/vmware/README.md)).
- `lab.sh` — one-command `up` / `down` / `status` wrapper.
- `docker/docker-compose.yml` — same containers without Terraform.
- `terraform-libvirt/` — full VMs via Terraform + libvirt/KVM (Linux alternative).
- `Vagrantfile` — full VirtualBox VMs provisioned by the same Ansible (alternative).

Full commands and per-OS prerequisites are in [`iac/README.md`](iac/README.md).

---

*This runbook documents the lab build only. It installs and arms the tools; it does not run any phishing campaign. Campaigns are performed under the [phishing campaign runbook](https://por1.atlassian.net/wiki/spaces/IHFICS/pages/14221525), inside the isolated lab, against fictional targets only.*
