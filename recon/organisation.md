# Fictional organisation — Harbourline Technologies

> **Task 2 (Reconnaissance, 10%) · Report section B.** Design artifact for the whole
> assignment: Tasks 2 and 3 target this organisation and its people.
>
> ⚠️ **Entirely fictional.** No real company, person, domain or email address. The
> domain `harbourline.io` and all people below exist only inside the isolated lab.
> Misuse of real identities would be an academic-integrity breach.
>
> _Note on scope: the unit's guide/template use "TechNoSinc Solutions"; the later
> "Selecting Your Fictional Organisation" PDF tells teams to build their own. This
> doc follows the PDF. If the coordinator confirms TechNoSinc must be used, the
> name/domain swap is trivial._

## Step 1 — Sector
Mid-sized **technology / managed-SaaS firm** providing a logistics-tracking platform
and managed IT to Australian freight and warehousing clients. It stores client PII,
shipment manifests, stored payment tokens and client admin credentials — a genuine
mix of technical and non-technical staff handling sensitive data.

## Step 2 — Size
- **Headcount:** 180 staff.
- **Sites:** Brisbane (HQ, ~130) and Melbourne (sales & support, ~50). Hybrid/remote common.
- **Departments:** Executive, Engineering & Product, IT & Infrastructure, Finance & Payroll,
  People & Culture (HR), Client Services & Sales.

## Step 3 — Name & tagline
- **Harbourline Technologies Pty Ltd**
- **Tagline (used in email footers):** *"Keeping cargo moving."*

## Step 4 — Structure (≥4 departments, named heads, hierarchy)

```
                         CEO — Marianne Doyle
          ┌───────────────┬──────────────┬─────────────────┬──────────────┐
      CTO (Eng/Product) CFO (Finance) Head of People  Head of Client Svcs  —
      Raj Patel        Lena Osei      Derek Kwan      Sophie Marchetti
          │
   IT & Infrastructure Mgr
   Aaron Fenwick  ◀── high-value spear-phish target (admin over SSO, M365, VPN)
```

| Department | Head | Non-technical? | Handles sensitive data |
|---|---|---|---|
| Executive | Marianne Doyle (CEO) | — | Board/strategy |
| Engineering & Product | Raj Patel (CTO) | No | Source, client configs |
| IT & Infrastructure | Aaron Fenwick (IT Manager, reports to CTO) | No | SSO, M365, VPN, all credentials |
| Finance & Payroll | Lena Osei (CFO) | **Yes** | Payroll, bank details, invoices |
| People & Culture (HR) | Derek Kwan | **Yes** | Employee PII, contracts |
| Client Services & Sales | Sophie Marchetti | Mostly | Client contacts, contracts |

## Step 5 — Digital footprint (each mapped to a phishing / SET use)

| Asset | Detail | Phishing / SET use |
|---|---|---|
| Domain | `harbourline.io` | GoPhish **sending domain** = fictional domain (matches checklist) |
| Email format | `first.last@harbourline.io` | Address list for campaigns |
| SSO | Okta at `login.harbourline.io` | SET-cloned Okta login → credential harvest (Campaign 2) |
| Email/collab | Microsoft 365 (Outlook, Teams, SharePoint) | Generic "mailbox full / storage" lure (Campaign 1) |
| Client portal | `portal.harbourline.io` | Spoofed "client flagged an issue" pretext |
| File sharing | SharePoint / OneDrive | "Shared document" lure linking to SET page |
| HR / payroll | Employment-Hero-style portal | "Update your bank details" lure at Finance/HR |
| VPN | GlobalProtect-style gateway | Pretext for "re-authenticate your VPN" |
| Helpdesk | Jira Service Management `help.harbourline.io` | Impersonated IT helpdesk (authority) |

## Narrative / backstory (≈210 words)
Harbourline Technologies grew fast after winning a national freight contract in 2024,
doubling headcount in eighteen months. Onboarding outpaced security maturity: SSO was
rolled out but MFA enrolment stalled at roughly seventy percent, and a backlog of
helpdesk tickets trained staff to expect, and trust, unsolicited IT emails. In the
weeks before the incident, three things lined up. First, Finance was mid-way through a
noisy migration to a new payroll provider, so "update your details" emails felt normal.
Second, a round of redundancies in Client Services left several staff anxious and
distracted. Third, a LinkedIn-style post from a developer revealed the firm's VPN
vendor and Okta tenant name.

**Threat actor:** an external, financially-motivated criminal crew specialising in
business-email-compromise and payroll-diversion fraud. Their motive is direct financial
gain — redirecting a payroll run and reselling harvested M365 credentials.

**Specific trigger event:** the crew bought access from a **disgruntled insider** in
Client Services (passed over in a promotion and facing redundancy), who supplied the
internal email-footer template, the current helpdesk ticket wording, and Aaron Fenwick's
name as IT Manager — letting the crew craft a highly convincing spear-phish against the
one account with the keys to everything.

## Insider-threat table

| Attribute | Detail |
|---|---|
| **Identity** | Jordan Avery — Client Services coordinator, 2 years' tenure |
| **Motive** | Grievance + money: passed over for promotion, on the redundancy list, approached on a forum |
| **Access** | Standard M365 + client portal; no admin, but sees internal email templates, org chart and helpdesk wording |
| **Action** | Leaks the branded email footer, live helpdesk phrasing and the IT Manager's identity to the external crew; does not touch systems directly |
| **Detection risk** | Low — uses only legitimate access; no malware, no privilege escalation; leak is over personal channels |
| **IR implication** | Containment must cover HR/insider process, not just technical controls; log review needs to correlate template leakage, not just logins |

## Human-factor mapping (each principle → a campaign)

| Principle | Where it's used |
|---|---|
| **Authority** | Campaign 2 spoofs the IT helpdesk / "CTO's office" to Aaron Fenwick |
| **Urgency** | Campaign 1 "your mailbox will be locked in 24h" |
| **Social proof** | "12 colleagues have already re-verified" line in Campaign 1 |
| **Familiarity** | Insider-supplied real footer + helpdesk wording make mail look internal |
| **Reciprocity** | "We've fixed your ticket — just confirm your login" helpdesk pretext |
| **Fear** | Finance lure: "payroll error, bank details will be frozen" |
| **Curiosity** | "Shared document: Redundancy_list_final.xlsx" lure |
| **Cognitive overload** | Timed during the payroll migration, when staff expect odd emails |
| **Insider trust** | The whole spear-phish is believable only because an insider vouched for the details |

## Employee profiles (≥5 — targets for recon & campaigns)

| # | Name | Role | Email | Behavioural cues |
|---|---|---|---|---|
| 1 | **Aaron Fenwick** | IT & Infrastructure Manager | aaron.fenwick@harbourline.io | **Primary spear target.** Admin over SSO/M365/VPN. Posts about the tech stack publicly; responds fast to "urgent" security mail |
| 2 | Priya Nair | Payroll Officer (Finance) | priya.nair@harbourline.io | Non-technical; mid payroll-provider migration; expects "update bank details" mail |
| 3 | Tom Castellano | Client Services coordinator | tom.castellano@harbourline.io | Anxious post-redundancies; clicks "shared document" links quickly |
| 4 | Jordan Avery | Client Services coordinator | jordan.avery@harbourline.io | **The insider.** Grievance + redundancy risk; knows internal templates |
| 5 | Dr Lena Osei | CFO | lena.osei@harbourline.io | Approves payments; high-value BEC target; travels, reads mail on mobile |
| 6 | Sam Whitfield | Junior developer | sam.whitfield@harbourline.io | New starter; eager to please IT; low security awareness; curiosity-driven |

## Validation checklist (from the PDF)
- [x] ≥5 employee profiles (6 above)
- [x] GoPhish **sending domain = fictional domain** (`harbourline.io`)
- [x] MailHog configured for that domain (set relay/sending profile to `@harbourline.io`)
- [x] ≥4 departments with named heads and a reporting hierarchy
- [x] Fictional name + tagline (footer-ready)
- [x] Digital footprint mapped to phishing/SET uses
- [x] 150–250 word backstory with actor type, motive and a trigger event
- [x] Insider table (identity, motive, access, action, detection risk, IR implication)
- [x] Human-factor mapping, each principle linked to a campaign
