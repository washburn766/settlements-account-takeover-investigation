# 01 — Scenario: The Redirected Settlements

> **Disclaimer:** Lone Star Freight Lines, its staff, owner-operators, vendors and banks are fictional, created for this portfolio project. All names, IP addresses, log records and dollar figures are invented. Nothing here comes from any real employer, vendor or person.

## What happened, in one paragraph

On Monday morning, Lone Star's bank called the Controller about two owner-operator settlement payments in that day's direct-deposit file. Both were going to accounts that had been opened recently at an online bank, and neither account had ever received a Lone Star payment before. The Controller held both payments. Lone Star's IT Manager then pulled six days of logs to answer four questions: **how the attacker got in, what they changed, whether anything else was touched, and why nobody noticed sooner.**

## Lone Star Freight Lines (recap)

Lone Star is the same fictional carrier used in this portfolio's [fleet risk assessment](https://github.com/washburn766/fleet-cybersecurity-risk-assessment) and [ransomware response plan](https://github.com/washburn766/ransomware-incident-response-plan).

| | |
|---|---|
| **Company** | Asset-based truckload carrier, Houston, TX |
| **Fleet** | 150 trucks: 110 company trucks, 40 leased owner-operators |
| **Office staff** | 40, including a two-person settlements team |
| **IT team** | 2 generalists (IT Manager and an IT technician), no dedicated security staff and **no SIEM** |
| **Settlements** | Owner-operator settlements are paid weekly by direct deposit (ACH) every Monday from the settlements module of Lone Star's cloud TMS |

## Systems involved

| System | Role in this incident |
|---|---|
| **Cloud TMS** (with settlements module) | Holds owner-operator profiles, settlement statements and **direct-deposit bank details**. Logins use a username and password; **MFA is available but not turned on** |
| **Microsoft 365 email** | Where the phishing email arrived |
| **Bank (fictional: Bayou Federal Bank)** | Processes Lone Star's Monday ACH file; its fraud team flagged the two payments |

## The people (fictional)

| Person | Role | Normal pattern |
|---|---|---|
| **Dana Reyes** | Settlements clerk | Works in the Houston office, Monday to Friday, about 7:30 AM to 4:30 PM. Can edit owner-operator bank details as part of her job |
| **Marcus Webb** | Settlements clerk | Same hours and access as Dana |
| **IT Manager** | Incident Lead | Runs the investigation |
| **Controller** | Finance Lead | Owns settlements and the bank relationship |

## The evidence: three log sources

Lone Star has no SIEM, so the IT Manager exported each source to CSV for the review window, **Tuesday, October 13 to Monday, October 19, 2026**, and loaded them into a SQLite database for analysis. (See [logs/](logs/) for the files and the load script.)

| File | Source | What one row is |
|---|---|---|
| `email_gateway.csv` | Microsoft 365 message trace and URL click logs | One email delivered to a Lone Star mailbox, or one click on a link in an email |
| `tms_logins.csv` | TMS authentication log | One login attempt: user, time, source IP, IP location, success or failure |
| `tms_audit.csv` | TMS audit trail | One view or change of a record: who did it, what changed, old and new value, time |

Times in all three files are recorded in **US Central time (Houston)**.

## What the investigation must answer

1. **Initial access:** How did the attacker get Dana's TMS password?
2. **Attacker activity:** When and from where did they log in, and what did they view or change?
3. **Scope:** Were other accounts, owner-operators or records affected?
4. **Detection gap:** What signals were in Lone Star's own logs before the bank called, and what alerts would have caught them?

## What this project demonstrates

- **Log analysis with SQL** across three related sources, joined by user, IP address and time
- **Alert triage**: separating attacker activity from normal settlements work
- **Written findings**: a minute-by-minute timeline backed by log evidence, and a one-page incident report for the owner
- **Detection engineering basics**: turning each red flag into an alert rule Lone Star could run, mapped to NIST CSF 2.0 (DE.CM, DE.AE)

*Next: [logs/](logs/), the evidence.*
