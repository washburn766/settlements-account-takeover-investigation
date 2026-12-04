# Settlements Account Takeover: A Log Investigation

A SQL-based security investigation of a phishing attack that redirected owner-operator pay at a fictional 150-truck carrier, from the first email to the incident report.

> **Disclaimer:** Lone Star Freight Lines, FreightCore TMS, Bayou Federal Bank, Nexa Digital Bank and every person named here are fictional. All log data was generated for this project. IP addresses use ranges reserved for documentation (RFC 5737) and all domains end in `.example`. Nothing comes from any real employer, vendor or person.

## The problem

Payment fraud is one of the most expensive cyber risks for small trucking companies, and it rarely looks like "hacking." A criminal steals one password, changes one bank account and waits for payday. Most small carriers have no security team and no SIEM, so the evidence sits in their logs unread.

In this scenario, Lone Star's bank calls on a Monday morning about two owner-operator settlement payments going to brand-new accounts. The IT Manager has six days of logs and four questions: **How did they get in? What did they change? What else did they touch? Why didn't we notice?**

## What I did

1. **Wrote the scenario** ([01-scenario.md](01-scenario.md)): the company, the systems, the people and the evidence available.
2. **Investigated three log sources with SQL** ([logs/](logs/), [02-investigation-queries.sql](02-investigation-queries.sql)): TMS logins (171 rows), the TMS audit trail (499 rows) and email gateway logs (243 rows), loaded into SQLite. 22 queries, from baseline to a combined timeline.
3. **Triaged the noise**: separated the attacker from a night dispatcher, early-shift dispatchers and remote workers who also log in at odd hours or from other places.
4. **Built the timeline and findings** ([03-timeline-and-findings.md](03-timeline-and-findings.md)): every step backed by a log record and the query that finds it.
5. **Wrote the incident report** ([04-incident-report.md](04-incident-report.md)): a plain-language summary for the owner, 11 fixes mapped to NIST CSF 2.0, 7 detection rules and the message to owner-operators.

## Key results

- **Three red flags each found the attacker on their own:** a 2 AM login, a login from a hosting provider in Virginia and bank changes with no signed form. Triage cut 16 odd-hour logins down to the 1 that mattered.
- **The same person in two places:** on Friday, the attacker logged in as the clerk from Virginia while she was working in the Houston office.
- **The attacker hid their tracks** by changing each owner-operator's contact email one minute before changing the bank details, so the TMS warning went to the attacker.
- **A phishing report was the missed chance.** A coworker reported the email 21 minutes after it arrived. A 5-minute log search would have stopped the attack before the attacker logged in.
- **$8,088.65 targeted, $0 lost.** The bank flagged the payments and both owner-operators were paid the same day, but detection came from luck, not a control. The 7 detection rules in the report would each have caught the attack days earlier.

## Run it yourself

1. Install [DB Browser for SQLite](https://sqlitebrowser.org/) (free).
2. Import the three CSV files in [logs/](logs/) as tables (step-by-step instructions in [logs/README.md](logs/README.md)), or run `python3 logs/build_database.py`.
3. Open [02-investigation-queries.sql](02-investigation-queries.sql) in the Execute SQL tab and run each query. Your results should match [03-timeline-and-findings.md](03-timeline-and-findings.md).

## Files

| File | What it is |
|---|---|
| [01-scenario.md](01-scenario.md) | The incident, the company, the systems and the evidence |
| [logs/](logs/) | Three log files, a data dictionary, normal patterns and a loader script |
| [02-investigation-queries.sql](02-investigation-queries.sql) | 22 commented SQL queries, in investigation order |
| [03-timeline-and-findings.md](03-timeline-and-findings.md) | Minute-by-minute timeline, triage results and 7 findings |
| [04-incident-report.md](04-incident-report.md) | Leadership summary, fixes, detection rules and owner-operator communication |

## Skills demonstrated

- **Log analysis with SQL:** filtering, aggregation, self-joins (impossible travel), subqueries and a `UNION ALL` timeline across three sources
- **Alert triage:** using a baseline of normal activity to separate real threats from false positives
- **Incident investigation:** initial access, attacker activity, scope and root cause
- **Detection engineering basics:** turning findings into alert rules with clear logic and owners
- **Written communication:** technical evidence for IT, a plain-language report for the owner and a message for drivers
- **Frameworks:** NIST CSF 2.0 (Protect, Detect, Respond)
- **Industry knowledge:** owner-operator settlements, direct-deposit change controls and carrier payment fraud

## Part of a series

This is one of four connected projects about the same fictional carrier:

1. [Fleet cybersecurity risk assessment](https://github.com/washburn766/fleet-cybersecurity-risk-assessment): found that payment fraud and identity fraud outranked ransomware (this incident is risk R1 happening)
2. [Telematics vendor risk review](https://github.com/washburn766/Telematics-Vendor-Risk-Review)
3. **Settlements account takeover investigation** (this project)
4. [Ransomware incident response plan](https://github.com/washburn766/ransomware-incident-response-plan)

## About me

I'm Scott Washburn, a transportation cybersecurity professional with more than 10 years in trucking operations, DOT/FMCSA compliance, carrier relations and driver management. I hold the Google Cybersecurity Professional Certificate, and I build security work grounded in how carriers actually run.

- LinkedIn: [linkedin.com/in/scottwashburn9](https://www.linkedin.com/in/scottwashburn9)
- GitHub: [github.com/washburn766](https://github.com/washburn766)
