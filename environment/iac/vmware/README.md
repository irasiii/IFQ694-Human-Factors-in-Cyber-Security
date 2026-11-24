# VMware Workstation Pro build path (full VMs)

Build the IFQ694 A3 lab as **real VMs** on VMware Workstation Pro, on your isolated **VMnet2** network, then configure them with the same Ansible roles used elsewhere. Artifacts only — review and run them yourself inside your lab.

> Reference machine: **VMware Workstation Pro 17.0.0**, `vmrun.exe` at `C:\development\software\VMware\VMware Workstation\vmrun.exe` (not on PATH), isolated network **VMnet2 = 192.168.153.0/24** (host-only, **NAT off**, DHCP off), fresh VMs built under **D:\k8s**, Ansible installed in **WSL**.

## Topology

| VM | Role | IP (VMnet2) | Tools |
|---|---|---|---|
| `kali` | Attacker | 192.168.153.10 | SET |
| `ubuntu` | Services + victim | 192.168.153.20 | GoPhish, MailHog (also the browser that opens lures) |

VMnet2 has no NAT, so the lab has **no internet route** — MailHog stays a true sink. (Add a dedicated `target1` at .30 later if you want a separate victim box; two VMs already meets the assignment's ≥2-VM floor.)

## Files

```
vmware/
  lab.ps1                  # PowerShell: start/stop/snapshot VMs (full vmrun path) + run Ansible in WSL
  lab.sh                   # same, driven from WSL (calls vmrun.exe via /mnt/c)
  terraform-vmrest/        # ADVANCED: Terraform via the Workstation REST API (optional)
../ansible/inventory.vmware.ini   # inventory for 192.168.153.x (reuses the shared roles)
../ansible/site.yml + roles/      # common, mailhog, gophish, set
```

## One-time setup (in the VMware GUI)

1. **Confirm VMnet2** in *Edit → Virtual Network Editor*: host-only, subnet `192.168.153.0/24`, **NAT disabled**, DHCP disabled (static IPs).
2. **Build two fresh VMs** under `D:\k8s` (`kali`, `ubuntu`). Remove your old k8s VMs first if you're reusing the space.
3. For **each** VM: set the **only** network adapter to *Custom → VMnet2*. No NAT/bridged adapter.
4. Install the OS, then in the guest:
   - set the static IP (netplan for Ubuntu, `/etc/network/interfaces.d/` for Kali — snippets in the main runbook §3),
   - `sudo apt install -y openssh-server`,
   - add your WSL public key (`~/.ssh/id_rsa.pub`) to the guest user's `~/.ssh/authorized_keys`.
5. Prove isolation from each guest (`ping 8.8.8.8` must fail; `ping 192.168.153.20` must work) and screenshot it.
6. Snapshot each VM as `clean-lab-ready`.

## One command

From **PowerShell**, in `environment\iac\vmware`:

```powershell
.\lab.ps1 up         # starts both VMs, waits for SSH, runs Ansible in WSL
.\lab.ps1 status
.\lab.ps1 snapshot   # snapshot both as clean-lab-ready
.\lab.ps1 revert
.\lab.ps1 down
```

Edit the paths at the top of `lab.ps1` if your VMX files aren't at `D:\k8s\<name>\<name>.vmx` or your WSL distro isn't `Ubuntu-22.04`. The script references the full `vmrun.exe` path because it isn't on PATH.

Prefer to drive everything from WSL? Use `./lab.sh up` instead (it calls `vmrun.exe` via `/mnt/c/...`).

## What Ansible does

`inventory.vmware.ini` points the shared roles at the VMnet2 IPs:

- `ubuntu` (group `services`) → `roles/mailhog` + `roles/gophish` (systemd services, GoPhish sending profile → MailHog `192.168.153.20:1025`).
- `kali` (group `attacker`) → `roles/set` (install + verify SET).

After `lab.ps1 up`, finish in the GoPhish UI (`https://192.168.153.20:3333`): change the admin password and confirm the sending profile relays a test into MailHog (`http://192.168.153.20:8025`).

> The Ansible roles download the MailHog/GoPhish binaries from GitHub. Do that **while the VM still has temporary outbound** (e.g. provision over a brief NAT adapter, or stage the binaries into `ansible/files/`), **then** switch to VMnet2-only for the campaigns. Isolation is required during campaigns, not during the build.

## Alternatives

- **Docker-primary** build (no full VMs): `../terraform/` + `../docker/` — see `../README.md`.
- **Terraform via vmrest** (declarative VM lifecycle): `terraform-vmrest/` — needs the Workstation REST API running; the vmrun scripts above are simpler and sufficient for this unit.
