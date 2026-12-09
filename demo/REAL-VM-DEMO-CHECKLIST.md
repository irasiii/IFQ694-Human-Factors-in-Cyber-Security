# Real-VM demo checklist (VMware kali + ubuntu)

> Run this on your own machine to drive and screenshot the lab on the **real VMs**
> (not the container stand-in). Everything stays inside the isolated VMnet2
> (`192.168.153.0/24`) segment — fictional org *Harbourline Technologies*,
> `harbourline.io`. No real addresses or people.

**Known facts about your lab (from the inventory):**
- kali = `192.168.153.10` (runs **SET**) · ubuntu = `192.168.153.20` (runs **GoPhish + MailHog**)
- Host-only VMnet2, no gateway, DHCP off, static IPs — a true sink.
- Both VMs have a snapshot **`clean-lab-ready`** you can revert to if anything breaks.
- VMware `vmrun.exe` is at `C:\development\software\VMware\VMware Workstation\vmrun.exe`.

Tip: take each screenshot at full window size, and **annotate** (red boxes/arrows) the
callouts named below — the brief awards marks for annotated evidence.

---

## 0. (Optional) reset to a clean state
In PowerShell on the host, if you want a fresh run:
```powershell
$vmrun = "C:\development\software\VMware\VMware Workstation\vmrun.exe"
& $vmrun -T ws revertToSnapshot "D:\k8s\ubuntu\ubuntu.vmx" clean-lab-ready
& $vmrun -T ws revertToSnapshot "D:\k8s\kali\kali.vmx"   clean-lab-ready
& $vmrun -T ws start "D:\k8s\ubuntu\ubuntu.vmx"
& $vmrun -T ws start "D:\k8s\kali\kali.vmx"
& $vmrun -T ws list        # should show both .vmx running
```

---

## 1. Task 1 — environment & isolation
On **either guest** (terminal inside the VM):
```bash
ip a                       # confirm the 192.168.153.x address
ping -c3 8.8.8.8           # MUST fail (Network unreachable) = isolated
ping -c3 192.168.153.20    # from kali: the other VM IS reachable
```
📸 **`01_isolation_proof.png`** — the failed internet ping + the successful in-lab ping,
side by side. Annotate: "no route to internet; lab hosts reachable."

📸 **`02_network_topology.png`** — your existing VMnet2 topology diagram (or draw: host
.1, kali .10, ubuntu .20, all on 192.168.153.0/24, no gateway).

---

## 2. Start the services
**On ubuntu (192.168.153.20):**
```bash
# MailHog (only SMTP relay: SMTP 1025, web UI 8025)
mailhog &                               # or: sudo systemctl start mailhog
# GoPhish (admin UI 3333)
cd /opt/gophish && sudo ./gophish &     # or: sudo systemctl start gophish
```
**On kali (192.168.153.10):**
```bash
sudo setoolkit
# 1) Social-Engineering Attacks → 2) Website Attack Vectors
# → 3) Credential Harvester Attack Method → 2) Site Cloner
# POST-back IP: 192.168.153.10
# URL to clone: your Okta/SSO login presented as login.harbourline.io
```

📸 **`03_mailhog_running.png`** — MailHog UI at `http://192.168.153.20:8025` (empty inbox, "Connected").
📸 **`04_gophish_login.png`** and **`05_gophish_dashboard.png`** — GoPhish at `https://192.168.153.20:3333`.
📸 **`06_set_clone_live.png`** — the SET-cloned `login.harbourline.io` page served from kali (`http://192.168.153.10/`), viewed from a browser on the ubuntu victim.

---

## 3. Task 3 — wire and launch the two campaigns (in GoPhish)
1. **Sending Profiles** → SMTP host `192.168.153.20:1025` (MailHog), ignore cert errors.
   - Profile A `from: it-support@harbourline.io` · Profile B `from: sso-alerts@harbourline.io`
2. **Landing Pages** → either point to the SET clone `http://192.168.153.10/`, **or** import
   `phishing/templates/landing-okta-clone.html` and tick **Capture Submitted Data + Capture Passwords**.
3. **Email Templates** → import `phishing/campaign1-generic-mailbox.html` and
   `phishing/campaign2-spear-okta.html`.
4. **Users & Groups** →
   - Campaign 1 (generic): Tom Castellano, Sam Whitfield
   - Campaign 2 (spear): Aaron Fenwick (IT Manager)
5. **Campaigns** → launch both; URL = `http://192.168.153.10` (SET) or `http://192.168.153.20` (GoPhish-hosted).

📸 **`07_sending_profile.png`**, **`08_templates_and_landing.png`** — the config.

---

## 4. Walk the victim journey (on the ubuntu victim browser)
1. Open MailHog `http://192.168.153.20:8025` → open each lure.
   📸 **`09_mailhog_inbox_lures.png`** (all lures) and **`10_spear_email_rendered.png`** (the Okta spear email — annotate the spoofed sender, urgency, authority, fake device IP).
2. Click the button in the spear email → lands on the clone → enter test creds → submit.
3. Back in GoPhish, open each campaign's results.
   📸 **`11_campaign1_metrics.png`**, **`12_campaign2_metrics.png`** — the sent/opened/clicked/submitted donuts.
   📸 **`13_captured_credentials.png`** — expand the target's timeline → **View Details** → the captured username/password (this is the key Task 3 evidence).

---

## 5. Save & reference
Put the PNGs in `phishing/evidence/` (overwriting or alongside the container ones) and
label each in Report Section C with what the victim saw and which human-factor principle
it exploited (Campaign 1 = urgency/social proof/fear; Campaign 2 = authority/urgency/familiarity).

**For the live VIVA:** have both VMs already running on the `clean-lab-ready` snapshot, the
three dashboards open in tabs, and walk the panel from lure → click → captured credential,
then show the failed internet ping as your isolation proof.
