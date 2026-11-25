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
../ansible/site.yml + roles/      # common, mailhog, gophish, set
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
- Enable `openssh-server` in both and add your WSL public key to `~/.ssh/authorized_keys`.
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

`inventory.vmware.ini` points the shared roles at the VMnet2 IPs:

- `ubuntu` (group `services`) → `roles/mailhog` + `roles/gophish` (systemd services, GoPhish sending profile → MailHog `192.168.153.20:1025`).
- `kali` (group `attacker`) → `roles/set` (install + verify SET).

After `lab.ps1 up`, finish in the GoPhish UI (`https://192.168.153.20:3333`): change the admin password and confirm the sending profile relays a test into MailHog (`http://192.168.153.20:8025`).

> The Ansible roles download the MailHog/GoPhish binaries from GitHub. If the clones no longer have outbound access, either provision over a brief NAT adapter and then switch back to VMnet2-only, or stage the binaries into `ansible/files/`. Isolation is required during campaigns, not during the build.

## Alternatives

- **Docker-primary** build (no full VMs): `../terraform/` + `../docker/` — see `../README.md`.
- **Terraform via vmrest** (declarative VM lifecycle): `terraform-vmrest/` — needs the Workstation REST API running; the vmrun scripts above are simpler and sufficient for this unit.
