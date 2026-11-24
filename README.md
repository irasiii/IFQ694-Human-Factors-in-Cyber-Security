# IFQ694 Human Factors in Cyber Security — Assignment 3

Incident response simulation: a team red-team exercise and incident response against a **fictional** mid-sized technology firm, followed by a written report and a live recorded demo.

- **Weight:** 40%
- **Due:** 11:59pm AEST, Friday 18 December 2026
- **Submission:** one Word/PDF report (template sections A–F) to Canvas, plus a live VIA demo

> ⚠️ **Ethics & safety.** Every activity runs **only** inside an isolated lab with no route to the internet or the university network. Never use real email addresses, real organisations or real people. All targets are fictional. Misuse of these techniques may breach the Cybercrime Act 2001.

## Project management

- **Jira board:** https://por1.atlassian.net/jira/software/projects/IHFICS/boards/40/backlog
- **Confluence space:** https://por1.atlassian.net/wiki/spaces/IHFICS
  - Assignment 3 overview · Requirements and marking · Lab setup · Runbooks · Meeting notes · Reflection notes

## Working conventions

Branches, commits and pull requests carry a Jira key (`IHFICS-<number>`) so they show up on the Jira issue. See [CONTRIBUTING.md](CONTRIBUTING.md) and the [integration page](https://por1.atlassian.net/wiki/spaces/IHFICS/pages/13729816) in Confluence.

## Assessment components

| # | Component | Weight | Jira epic |
|---|-----------|--------|-----------|
| 1 | Environment setup | 10% | IHFICS-2 |
| 2 | Reconnaissance (incl. fictional org) | 10% | IHFICS-3 |
| 3 | Phishing & social engineering | 20% | IHFICS-4 |
| 4 | Incident response | 15% | IHFICS-5 |
| 5 | Written reflection (800–1,200 words) | 15% | IHFICS-6 |
| 6 | Live demonstration & Q&A | 30% | IHFICS-8 |

## Mandatory tools (lab only)

- **MailHog** — the only permitted SMTP relay (SMTP `1025`, web UI `8025`)
- **GoPhish** — campaigns, templates, landing pages, metrics (admin UI `3333`), relaying through MailHog
- **SET** (setoolkit) — cloned credential-harvesting portal, spear-phishing, pretexting
- A hypervisor with ≥2 VMs: a Kali attacker plus at least one target

## Repository layout

```
docs/               Supporting notes and references (requirements live in Confluence)
environment/        Lab build notes, tool versions, config
  diagrams/         Network topology diagram(s)
recon/              Fictional organisation design, employee profiles, recon log
  scans/            Raw Nmap / Netdiscover output
phishing/           Campaign plans and evidence
  templates/        GoPhish email templates and landing pages
  evidence/         Annotated screenshots, MailHog captures, GoPhish exports
incident-response/  IoCs, containment/eradication/recovery notes, timeline
reflection/         Individual reflection notes and the final reflection
report/             Draft report sections (A–F) and the assembled document
demo/               Slides, run-sheet, Q&A prep
```

## Evidence conventions

- Screenshot names: `YYYYMMDD-HHMM_tool_what.png` (e.g. `20261208-1415_mailhog_campaign1-headers.png`)
- Keep raw tool outputs beside the screenshots in each `evidence/` or `scans/` folder
- Annotate every screenshot before it goes in the report
- Log each step with a timestamp so the incident-response timeline can be rebuilt

## Team

| Area | Owner |
|------|-------|
| Lab environment | _TBC_ |
| Organisation & recon | _TBC_ |
| Phishing & SET | _TBC_ |
| Incident response | _TBC_ |
| Reflection & report editing | _TBC_ |
