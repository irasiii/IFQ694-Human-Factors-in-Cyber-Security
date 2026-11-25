# VMware Workstation Pro build path (full VMs)

Build the IFQ694 A3 lab as **real VMs** on VMware Workstation Pro, on the isolated **VMnet2** network, then configure them with the same Ansible roles used by the Docker path. This path is additive — the Docker-primary work in `../terraform/` and `../docker/` is unchanged.

> Reference machine: VMware Workstation Pro 17.0.0, `vmrun.exe` at `C:\development\software\VMware\VMware Workstation\vmrun.exe` (not on PATH), host-only **VMnet2 = 192.168.153.0/24** with **NAT off**, full clones under **D:\k8s**, Ansible in **WSL** (`Ubuntu-22.04`).

## Topology

| VM | Role | Static IP (VMnet2) | Source VMX | Clone VMX |
|---|---|---|---|---|
| `kali` | Attacker / SET | 192.168.153.10 | `C:\Kali-zSecurity\Kali 2024 x64 Customized by zSecurity v1.0.15.vmx` | `D:\k8s\kali\kali.vmx` |
| `ubuntu` | Services + victim: GoPhish, MailHog | 192.168.153.20 | `F:\QUT\vm\ubuntu-20\Ubuntu 64-bit.vmx` | `D:\k8s\ubuntu\ubuntu.vmx` |

VMnet2 is host-only with no NAT, so the lab has no internet route — MailHog stays a true sink. Two VMs meet the assignment's ≥2-VM floor.

> **Actual host check:** `vmrun -T ws listHostNetworks` still displays `vmnet2 hostOnly DHCP=true` from VMware's cached network database, even though the VMnet2 DHCP block in `C:\ProgramData\VMware\vmnetdhcp.conf` has been commented out (backup: `vmnetdhcp.conf.ifq694.bak`), the `VMnetDHCP` service is **Stopped/Disabled**, and there is **no UDP/67 listener on 192.168.153.1**. No DHCP server can serve that segment. NAT is off and `VMware NAT Service` is also Stopped/Disabled. If your marker wants the GUI flag cleared as well, use *Edit → Virtual Network Editor*; never enable NAT.

> **Boot prerequisite:** `VMAuthdService` (VMware Authorization Service) was **Stopped/Disabled** on this PC, which makes `vmrun start` fail with "VMware Workstation failed to start the VMware Authorization Service." Set it to **Manual** and start it once from an elevated PowerShell: `Set-Service VMAuthdService -StartupType Manual; Start-Service VMAuthdService`. Leave `VMnetDHCP` and `VMware NAT Service` disabled — that matches the isolated, no-NAT lab.

> **Guest Tools caveat:** these cloned images do not always start VMware Tools. `vmrun` guest operations (`captureScreen`, `getGuestIPAddress`, `runProgramInGuest`, soft reset) require Tools to be **running**. Check with `vmrun -T ws checkToolsState <vmx>`. If it reports `installed` but not `running`, use `vmrun -T ws reset <vmx> hard` from the host, then retry. If tools still do not start, set the guest IPs from the VM console and skip automated guest operations.

> **MKS console crash:** this host showed `VMware Workstation unrecoverable error: (mks) ISBRendererComm: Lost connection to mksSandbox` for the Ubuntu clone. The Ubuntu source had `mks.enable3d = "TRUE"` and an 8 GB `svga.graphicsMemoryKB`; `prepare` now forces `mks.enable3d = "FALSE"` and `svga.graphicsMemoryKB = "262144"` to avoid that renderer crash. If it still appears, restart the `vmware.exe` UI process (the VMs keep running), then use `vmrun -T ws reset <vmx> hard` if the guest itself hangs.

The VMs in `E:\IFQ507` are **VirtualBox** machines (`.vbox` / VirtualBox `.vmdk`), not VMware VMs, so `vmrun` cannot clone them. They are left untouched.

## Storage layout

Each cloned VM is self-contained in one folder — VMX, VMDKs, NVRAM and snapshots stay together:

```text
D:\k8s\
  kali\
    kali.vmx
    ...vmdk files...
  ubuntu\
    ubuntu.vmx
    ...vmdk files...
```

`prepare` rewrites each clone's network to a **single** NIC on `VMnet2`, removes inherited NAT/host-only adapters and stale shared folders, assigns fixed MAC addresses, and clears stale `.lck` / `.vmem` / `.nvram` files. Source VMs are never modified.

## Files

```text
vmware/
  lab.ps1                  # PowerShell: clone/prepare/start/snapshot/revert + run Ansible in WSL
  lab.sh                   # same, driven from WSL (calls vmrun.exe via /mnt/c)
  terraform-vmrest/        # ADVANCED: Terraform via the Workstation REST API (optional)
../ansible/inventory.vmware.ini   # inventory for 192.168.153.x (reuses the shared roles)
../ansible/group_vars/vmware.yml  # VMnet2 overrides; activates the staged-binary path
../ansible/site.yml + roles/      # common, mailhog, gophish, set
../ansible/files/                 # verified MailHog + GoPhish binaries and VMware SMTP profile template
```

## One-command sequence (PowerShell)

From `environment\iac\vmware`:

```powershell
.\lab.ps1 clone     # full-clone both source VMs into D:\k8s\<name>\
.\lab.ps1 prepare   # one VMnet2 NIC per clone; strip inherited shared folders
.\lab.ps1 up        # prepare, start both VMs, wait for SSH, run Ansible in WSL
.\lab.ps1 status
.\lab.ps1 snapshot  # snapshot both as clean-lab-ready
.\lab.ps1 revert
.\lab.ps1 down
```

Prefer WSL? Use `./lab.sh clone|prepare|up|status|snapshot|revert` instead.

## One-time guest setup before `up`

The clones keep their installed OS and packages. Because the inventory uses fixed addresses, set the guest IPs once inside each VM:

- `kali`: static `192.168.153.10/24`, gateway omitted (no NAT).
- `ubuntu`: static `192.168.153.20/24`, gateway omitted (no NAT).
- Enable `openssh-server` in both and add your WSL public key (`~/.ssh/id_rsa.pub`) to `~/.ssh/authorized_keys`. The inventory uses `irasras` on Ubuntu and `kali` on Kali.
- For this isolated lab only, install a lab-scoped sudoers file (`/etc/sudoers.d/ifq694-ansible`) granting that user passwordless sudo so Ansible can run non-interactively. Do not commit any guest password.
- UFW was active on the Ubuntu clone with a default DROP input policy. From the host/WSL, allow the lab subnet: `sudo ufw allow from 192.168.153.0/24 to any port 80 proto tcp` (plus `22`, `1025`, `3333`, `8025`, `8080` as needed), then `sudo ufw reload`. Without port 80, the phish-server check times out from outside the services VM.
- Prove isolation: `ping 192.168.153.20` succeeds from Kali; `ping 8.8.8.8` fails from both. Screenshot this.
- Take the `clean-lab-ready` snapshot only after this is verified.

### Verified isolation (25 Nov 2026)

Both guest IPs are now configured persistently and the isolation requirement has been checked end to end:

- Kali `eth0` = `192.168.153.10/24`; Ubuntu `ens33` = `192.168.153.20/24`; **neither guest has a default route**.
- Host ping succeeds to both addresses; ARP shows the intended static MACs `00:50:56:2A:00:0A` and `00:50:56:2A:00:14`.
- Kali ↔ Ubuntu pings succeed. From each guest, `ping 8.8.8.8` fails with `Network is unreachable`; Ubuntu's `curl https://example.com` also fails with DNS resolution.
- Both VMX files have exactly one NIC: `custom` → `VMnet2`, static MAC. `VMnetDHCP` and `VMware NAT Service` are Stopped/Disabled, and there is no DHCP listener on `192.168.153.1`.
- Evidence: [`../../20261125-1435_vmware-network-isolation.png`](../../20261125-1435_vmware-network-isolation.png) and [`../../20261125-1435_vmware-network-isolation.txt`](../../20261125-1435_vmware-network-isolation.txt).

> The `*_EXIT=0` markers in the transcript are an artefact of the guest shell; the empty default-route output and the explicit `Network is unreachable` / DNS error text are the authoritative proof.

## What Ansible does

`inventory.vmware.ini` points the shared roles at the VMnet2 IPs and includes both VMs in the `[vmware]` parent group:

- `ubuntu` (group `services`) → `roles/common` + `roles/mailhog` + `roles/gophish` (systemd services, GoPhish sending profile → MailHog `192.168.153.20:1025`).
- `kali` (group `attacker`) → `roles/common` + `roles/set` (verify the installed SET package and Apache web root).

`group_vars/vmware.yml` holds the VMnet2 overrides and sets `use_staged_binaries: true`. The Docker/Vagrant default remains `false` in `group_vars/all.yml`, so the original build path still uses `get_url` from GitHub and is unchanged. On VMware, the roles copy the verified staged files from `ansible/files/` instead:

| Staged file | Version | SHA-256 |
|---|---|---|
| `MailHog_linux_amd64` | v1.0.1 | `E2ED634DED49929F089B20045581955ED217672078FD86082DD7A6C67C5D09C7` |
| `gophish-v0.12.1-linux-64bit.zip` | 0.12.1 | `44F598C1EEB72C3B08FA73D57049022D96CEA2872283B87A73D21AF78A2C6D47` |

The gophish role also generates a **lab-only self-signed admin certificate** at `/opt/gophish/gophish_admin.crt` / `.key` (mode `0600`) because the isolated guests cannot obtain a public certificate. The browser warning on `https://192.168.153.20:3333` is expected.

After `lab.ps1 up`, finish in the GoPhish UI (`https://192.168.153.20:3333`): change the admin password and confirm the sending profile relays a test into MailHog (`http://192.168.153.20:8025`). A VMnet2-specific profile template is available at `../ansible/files/sending-profile-mailhog.vmware.json` (`name=MailHog (VMnet2 lab)`, `host=192.168.153.20:1025`, fictional `from_address`). For the final check it was created through `/api/smtp/`; the API key was read from the local database in memory and is not stored in the repo.

### Verified provisioning (25 Nov 2026)

`ansible-playbook -i inventory.vmware.ini site.yml` completed with no failed tasks. Post-run checks on the isolated segment:

- MailHog UI loads at `http://192.168.153.20:8025`; SMTP `:1025` is listening.
- GoPhish admin answers on `https://192.168.153.20:3333` and redirects to `/login`; the phish server answers on `http://192.168.153.20/` (404 until a campaign landing page is configured).
- Kali's Apache/SET web root returns `HTTP/1.1 200 OK` on `http://192.168.153.10/`.
- GoPhish `/api/smtp/` created `MailHog (VMnet2 lab)` (HTTP 201), and `/api/util/send_test_email` returned HTTP 200 with `success=true`. MailHog shows two captures: *Default Email from Gophish* and *MailHog provisioning smoke test*.
- Isolation was re-proved **after** services started: neither guest has a default route; lab pings succeed; `8.8.8.8` is `Network is unreachable` and `https://example.com` cannot resolve.

Evidence: [`../../20261125-2024_vmware-services-verification.txt`](../../20261125-2024_vmware-services-verification.txt), [`../../20261125-2031_vmware-services-followup.txt`](../../20261125-2031_vmware-services-followup.txt), [`../../20261125-2031_vmware-mailhog-inbox.png`](../../20261125-2031_vmware-mailhog-inbox.png), [`../../20261125-2031_vmware-set-web-server.png`](../../20261125-2031_vmware-set-web-server.png).

## Alternatives

- **Docker-primary** build (no full VMs): `../terraform/` + `../docker/` — see `../README.md`.
- **Terraform via vmrest** (declarative VM lifecycle): `terraform-vmrest/` — needs the Workstation REST API running; the vmrun scripts above are simpler and sufficient for this unit.
