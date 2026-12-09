# Harbourline phishing lab — how it was built and how it works

> **IFQ694 Assignment 3 — live demonstration walkthrough.**
> Covers Task 1 (environment), Task 2 (recon) and Task 3 (exploitation / social
> engineering). Every screenshot in `demo/screenshots/` and `phishing/evidence/`
> is a **real capture** of this lab running — GoPhish and MailHog serving live
> traffic, not a mock-up. All activity is in-lab and fictional (org *Harbourline
> Technologies*, domain `harbourline.io`). No real person, address or company is
> involved.

Built and captured: **9 December 2026**.

### Two faithful representations of the same lab
- **The assessed lab (the real VMs):** two VMware Workstation guests — **kali**
  (`192.168.153.10`, Kali 2024.3) and **ubuntu** (`192.168.153.20`, Ubuntu 20.04),
  sitting alone on the host-only segment **VMnet2 = 192.168.153.0/24** (no gateway,
  DHCP disabled, static IPs — a genuinely isolated sink), each with a
  `clean-lab-ready` snapshot. The VM *hosts* were hand-built in VMware, but the lab
  itself is provisioned **as code**: **Terraform drives Ansible**, and Ansible
  installs and configures the software onto the guests — **SET** on kali,
  **GoPhish + MailHog** on ubuntu (MailHog the only mail relay; GoPhish relays
  through it). See `environment/iac/terraform/` and `environment/iac/ansible/`.
- **The container stand-in (used for the captures in this document):** the repo's
  documented Docker Compose variant (`environment/iac/docker/docker-compose.yml`),
  which brings up the **identical** MailHog + GoPhish services on an isolated,
  internet-sinkholed bridge network. It reproduces the exact attack chain end to
  end and is what the screenshots below show.

Both paths run the same tools, the same campaigns and the same isolation model; the
screenshots in this document are from the container run.

---

## 1. Architecture at a glance

| Component | Image / tool | Lab IP | Ports | Role |
|---|---|---|---|---|
| MailHog | `mailhog/mailhog:v1.0.1` | 172.30.0.20 | 1025 (SMTP), 8025 (web inbox) | The **only** SMTP relay. Captures every lure; nothing leaves the lab. |
| GoPhish | `gophish/gophish:0.12.1` | 172.30.0.10 | 3333 (admin HTTPS), 80 (phishing server) | Campaigns, templates, the cloned landing page, click/credential metrics. |
| `labnet` | Docker bridge, `internal: true` | 172.30.0.0/24 | — | No route to the internet (true sink). |

The attacker role (recon + driving the campaigns) and the victim role (opening,
clicking, submitting credentials) are both exercised against these two hosts, the
same way a Kali attacker + target workstation would in the VM build.

---

## 2. How it was built (real commands, real output)

### 2.1 Bring the isolated stack up
The repo ships the stack as code. The one correction made during the build: the
compose file pinned GoPhish as `v0.12.1`, but the published Docker Hub tag is
`0.12.1` (no `v`). Fixed in `environment/iac/docker/docker-compose.yml`.

```bash
docker compose -f environment/iac/docker/docker-compose.yml up -d
# or the explicit equivalent used in this capture:
docker network create --driver bridge --internal --subnet 172.30.0.0/24 labnet
docker run -d --name ifq694-mailhog --network labnet --ip 172.30.0.20 \
  -p 127.0.0.1:1025:1025 -p 127.0.0.1:8025:8025 mailhog/mailhog:v1.0.1
docker run -d --name ifq694-gophish --network labnet --ip 172.30.0.10 \
  -e GOPHISH_INITIAL_ADMIN_PASSWORD=changeMe_lab_only \
  -p 127.0.0.1:3333:3333 -p 127.0.0.1:8080:80 gophish/gophish:0.12.1
```

### 2.2 Prove the lab is isolated (Task 1 HD requirement)
`recon/scans/lab-isolation-and-versions.txt` holds the full capture. The key proof:

```
$ docker exec ifq694-mailhog ping -c2 8.8.8.8
PING 8.8.8.8 (8.8.8.8): 56 data bytes
ping: sendto: Network unreachable          <-- no egress: the lab is a true sink
```

`docker network inspect labnet` confirms `internal=true` on subnet `172.30.0.0/24`.

### 2.3 Wire GoPhish → MailHog → cloned portal
Configured through the GoPhish REST API (reproducible, but identical to the admin UI):

- **Sending profiles** → SMTP host `172.30.0.20:1025` (MailHog), from
  `it-support@harbourline.io` (Campaign 1) and `sso-alerts@harbourline.io` (Campaign 2).
- **Landing page** → `phishing/templates/landing-okta-clone.html`, a credential-harvest
  clone of `login.harbourline.io` with **Capture Submitted Data + Capture Passwords** on
  (the SET "Site Cloner" role, hosted inside GoPhish here).
- **Email templates** → the repo's `phishing/campaign1-generic-mailbox.html` and
  `phishing/campaign2-spear-okta.html`.
- **Groups** → recon-selected targets from `recon/recon-log.md`.

---

## 3. How it works — the attack, end to end

### Task 2 — Reconnaissance → `recon/scans/nmap-lab-services.txt`
A real Nmap sweep of the lab segment discovered the hosts and services an attacker
would pivot from:

```
$ nmap -sn 172.30.0.0/24          # host discovery -> 172.30.0.10, 172.30.0.20 up
$ nmap -sV -Pn -p 25,80,443,1025,3333,8025,8080 172.30.0.10 172.30.0.20
172.30.0.20  1025/tcp open smtp   MailHog ESMTP
             8025/tcp open http   Golang net/http (MailHog web inbox)
172.30.0.10  3333/tcp https       GoPhish admin
```
Target selection (6 employee profiles) is justified in `recon/recon-log.md`.

### Task 3 — Two campaigns launched, lures delivered
Both campaigns launched and relayed cleanly through MailHog.
**Evidence — `phishing/evidence/mailhog_inbox_all-lures.png`:** the MailHog inbox
with all three lures (2 generic + 1 spear), each from a spoofed `@harbourline.io`
sender.

**Evidence — `phishing/evidence/mailhog_campaign2_spear-okta.png`:** the spear-phish
to the IT Manager, rendered. Phishing indicators to annotate in the report:
- Spoofed display sender *Okta Security* `<sso-alerts@harbourline.io>` (lookalike authority).
- **Authority** (super-admin account), **urgency** ("within 30 minutes", "org-wide SSO lockout").
- Suspicious device detail `Kali/Linux, IP 203.0.113.44` engineered to alarm a technical reader.
- A single action button pointing at the cloned portal, not a real Okta domain.

### The victim journey → credential capture
A victim clicking the button lands on the cloned portal.
**Evidence — `phishing/evidence/set_clone_login.png`:** the fake
`login.harbourline.io` sign-in page the victim sees, served live by the GoPhish
phishing server with a per-recipient `?rid=` tracker.

When the high-value target (Aaron Fenwick, IT & Infrastructure Manager) submitted
credentials, GoPhish recorded the full kill chain.
**Evidence — `phishing/evidence/captured-credentials.png`:** the per-target timeline
— *Email Sent → Opened → Clicked Link → Submitted Data* — with the captured
`username` and `password` plainly visible and a *Replay Credentials* button.

### Metrics / dashboards
- **`phishing/evidence/gophish_dashboard_overview.png`** — aggregate funnel across both
  campaigns: 3 sent, 3 opened, 2 clicked, 1 credential set captured.
- **`phishing/evidence/gophish_campaign2_metrics.png`** — Campaign 2 donuts: 1/1/1/1
  (sent/opened/clicked/submitted) — a 100% compromise of the spear target.
- **`phishing/evidence/gophish_campaign1_metrics.png`** — Campaign 1 generic: 2 sent,
  2 opened, 1 clicked, 0 submitted (the realistic lower conversion of a broad lure).

The raw, machine-readable results are in
`phishing/evidence/campaign_results_raw.json` and `campaign-summary.txt`.

---

## 4. Result funnel (what the demo shows)

| Target | Role | Campaign | Opened | Clicked | Credentials |
|---|---|---|---|---|---|
| Aaron Fenwick | IT & Infrastructure Mgr | 2 — Okta spear | ✅ | ✅ | **✅ captured** |
| Tom Castellano | Client Services | 1 — mailbox-full | ✅ | ✅ | — |
| Sam Whitfield | Junior Developer | 1 — mailbox-full | ✅ | — | — |

The spear-phish beats the generic lure — the exact human-factors point the report
makes (authority + urgency + insider-sourced familiarity vs. a broad, lower-trust lure).

---

## 5. Human-factor mapping (for Section C of the report)

| Campaign | Principle(s) exploited | Why it worked |
|---|---|---|
| 1 — M365 mailbox full | Urgency, social proof, fear | "98% full / 12 colleagues already re-verified / 24 hours" pressures a quick click. |
| 2 — Okta admin alert | **Authority**, urgency, familiarity | Impersonated SSO security + helpdesk wording (insider-supplied) makes a technical admin act against his own training. |

---

## 6. Reproduce / re-run the demo live

```bash
# 1. stand up (isolated)
docker compose -f environment/iac/docker/docker-compose.yml up -d
# 2. open the dashboards
#    GoPhish admin :  https://172.30.0.10:3333  (admin / changeMe_lab_only)
#    MailHog inbox :  http://172.30.0.20:8025
# 3. in GoPhish: import templates + landing page, add the sending profiles
#    and groups, then launch Campaign 1 and Campaign 2.
# 4. click a lure's button in MailHog to walk the victim journey live;
#    watch Opened/Clicked/Submitted update on the GoPhish dashboard.
```

Tear down with `docker compose ... down` (or `docker rm -f ifq694-gophish
ifq694-mailhog`). Because `labnet` is `internal`, nothing the lab sends can ever
reach a real mailbox.

---

## 7. Evidence index

| File | Shows |
|---|---|
| `recon/scans/lab-isolation-and-versions.txt` | Tool versions, network, **isolation proof** |
| `recon/scans/nmap-lab-services.txt` | Real Nmap host discovery + service scan |
| `phishing/evidence/mailhog_inbox_all-lures.png` | All 3 lures delivered via MailHog |
| `phishing/evidence/mailhog_campaign2_spear-okta.png` | Spear email rendered (indicators) |
| `phishing/evidence/set_clone_login.png` | Cloned `login.harbourline.io` portal |
| `phishing/evidence/gophish_dashboard_overview.png` | Aggregate campaign funnel |
| `phishing/evidence/gophish_campaign1_metrics.png` | Campaign 1 metrics |
| `phishing/evidence/gophish_campaign2_metrics.png` | Campaign 2 metrics |
| `phishing/evidence/captured-credentials.png` | Full kill chain + captured credentials |
| `phishing/evidence/campaign_results_raw.json` / `campaign-summary.txt` | Raw results |
| `phishing/templates/landing-okta-clone.html` | The landing-page source |
