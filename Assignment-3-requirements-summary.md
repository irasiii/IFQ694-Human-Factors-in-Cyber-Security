# IFQ694 Assignment 3: Incident response simulation (requirements summary)

Source: Canvas assignment page, the Report guide (DOCX), the Report template (DOCX), and "Selecting Your Fictional Organisation" (PDF), all read on 24 Nov 2026. The 45 MB Virtual Environment Runbook was not read.

## Key facts
| Item | Detail |
|---|---|
| Due | 11:59pm AEST, Friday 18 December 2026 (Assignment Week) |
| Weight | 40% (100 points) |
| Format | Team and individual. Same team as Assignment 2 |
| Submission | One document (Word or PDF): the completed report template, with screenshots, logs and tool outputs as numbered, labelled appendices. Upload to Canvas |
| Oral (VIA) | Live, recorded, lockdown browser. Bring photo ID. PowerPoint must be installed at its default path. Every team member must present at least one part |
| GenAI | Allowed, but you must acknowledge and reference it (APA via QUT cite\|write) |

## Scenario
You are both Red Team operator and incident responder for a fictional mid-sized technology firm that has had targeted phishing and a suspected insider helping an outside attacker. The guide names the firm **TechNoSinc Solutions**. The PDF instead asks you to design your own fictional organisation (see "Unclear points").

## Mandatory tools (only inside the isolated lab)
- **MailHog**: the only SMTP relay allowed (port 1025, web UI on 8025)
- **GoPhish**: campaigns, templates, landing pages and metrics (admin UI on 3333). Relays mail through MailHog
- **SET** (setoolkit): cloned credential-harvesting page, spear-phishing and pretexting
- A hypervisor with at least 2 VMs: Kali as the attacker plus at least one target

Ethics: never use real email addresses, real organisations or real people. Misuse may breach the Cybercrime Act 2001.

## Tasks and marks
| # | Task | Weight | What it requires | To reach High Distinction |
|---|---|---|---|---|
| 1 | Environment setup | 10% | Lab isolated from outside networks; MailHog reachable from attacker and targets; GoPhish relaying through MailHog; SET working; a network diagram showing VMs, IPs and tool integration; a screenshot of each tool's dashboard | Advanced networking (VLANs, custom DNS), complete documentation, verified screenshots |
| 2 | Reconnaissance | 10% | OSINT on the fictional organisation; Nmap or Netdiscover scans; profiles of at least 3 employees (name, role, email, behavioural cues); a structured recon log | Thorough OSINT and network recon, clear target profiles, several recon frameworks |
| 3 | Exploitation / social engineering | **20%** | At least 2 GoPhish templates (one generic, one spear-phish at a high-value target such as the IT Manager); a SET-cloned internal portal for credential harvesting; evidence of (a) MailHog delivery, (b) GoPhish clicks, (c) captured credentials; an insider-threat scenario; annotations on every screenshot | Custom lures, GoPhish and SET used together, MailHog captures analysed |
| 4 | Incident response | 15% | Follow NIST SP 800-61 or SANS PICERL: detection and IoCs, containment, eradication, recovery, plus a post-incident review (timeline, root cause, human-factor contribution) | All phases covered, lessons applied, framework followed |
| 5 | Written reflection | 15% | **800–1,200 words** covering technical challenges, human-factors analysis (with theory such as Cialdini or the SANS maturity model), ethics, lessons learned and future practice | Insightful and grounded in theory, critically evaluates decisions, excellent writing |
| 6 | Live demonstration and Q&A | **30%** | Tour of the lab with all 3 tools running; the GoPhish dashboard and its metrics; MailHog emails with phishing indicators annotated; the reasoning behind at least 1 IR decision. The Q&A tests your decisions, the limitations and ethics | Confident and fluent, everything shown, answers in depth |

## Report template sections
- A: Environment (topology diagram, tool versions, configuration notes)
- B: Recon log (the organisation, 3 target employees, network findings)
- C: Attack evidence (Campaign 1 generic, Campaign 2 spear-phish, MailHog captures, GoPhish metrics, insider threat, SET landing page)
- D: IR (IoCs and detection, containment, eradication, recovery, timeline, root cause)
- E: Reflection (800–1,200 words)
- F: Appendices

## Fictional organisation guide (PDF)
- **Never base it on a real company.** Using real names is an academic-integrity breach
- Step 1, sector: pick one with a mix of technical and non-technical staff that handles sensitive data
- Step 2, size: 50–500 staff. State headcount, sites and departments
- Step 3, name: clearly fictional, with a tagline (it appears in email footers)
- Step 4, structure: at least 4 departments with named heads, including an IT team and a non-technical department. Show the reporting hierarchy
- Step 5, digital footprint: fictional domain, email format, portals, cloud file sharing, HR/payroll, VPN and helpdesk, each mapped to a phishing or SET use
- Narrative: a backstory of 150–250 words answering at least 4 of the prompts; the threat-actor type and motive; a specific trigger event
- Insider table: identity, motive, access, action, detection risk and IR implication
- Human-factor mapping: authority, urgency, social proof, familiarity, reciprocity, fear, curiosity, cognitive overload and insider trust. Link each campaign to one of them
- Validation checklist: requires at least **5** employee profiles, a GoPhish sending domain that matches your fictional domain, and MailHog configured for that domain

## Unclear points to raise on the Assignment 3 Q&A board
1. **Length mismatch.** The Canvas page says 20 minutes of presentation plus 10 minutes of Q&A. The guide says a 15–20 minute demo plus 5–10 minutes of Q&A. Neither says whether that time is per team or per student.
2. **Which organisation to use.** The guide and template use TechNoSinc Solutions. The PDF, added on 20 May, tells you to create your own. Confirm whether a custom organisation replaces TechNoSinc.
3. **Number of employees.** Task 2 asks for at least 3 targets. The PDF checklist asks for at least 5 profiles.
4. **"Team and individual."** Nothing explains how the team mark and individual marks are split, or whether everyone submits the same report.
5. **Missing section.** The Canvas page points to a "Submission details overview" section that does not appear on the page.
6. **"Scenario pack".** Task 2 mentions OSINT assets "provided in the lab scenario pack". None of the four attachments is that pack.
7. **Report length.** Only the reflection has a word limit (800–1,200 words). Nothing caps the report as a whole.
8. **Unit code.** The PDF's header says "IFN694", not IFQ694.

## Milestones (team meetings)
- Week 6: roles and environment setup
- Week 7: recon and running the campaign
- Week 8: incident response, reflection, finalising the report and preparing the demo
