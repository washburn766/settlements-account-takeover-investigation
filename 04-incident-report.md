# 04 — Incident Report: Redirected Owner-Operator Settlements

> **Disclaimer:** Lone Star Freight Lines, its people and all figures are fictional, created for this portfolio project.

| | |
|---|---|
| **Prepared for** | Owner, Lone Star Freight Lines |
| **Prepared by** | IT Manager (Incident Lead), with the Controller |
| **Incident** | Settlements account takeover and payment redirection |
| **Attacker access** | Wednesday, Oct 14, 2:10 AM to Monday, Oct 19, 11:14 AM (5 days, 9 hours) |
| **Status** | Contained. Owner-operators paid. Fixes under way |

## Summary for leadership

A criminal tricked one of our settlements clerks into typing her TMS password into a fake login page, then used it to send two owner-operators' pay to the criminal's own bank account. **Our bank caught it before any money left. Both owner-operators were paid on time, the same day.**

The bigger lesson: **our own systems recorded every step of the attack for five days, and nobody was looking.** The fixes below close that gap. Most of them use features we already pay for.

## Impact

| Area | Impact |
|---|---|
| **Money** | $8,088.65 targeted across 2 payments. **$0 lost.** Both payments were held and reissued to the correct accounts |
| **Owner-operators** | 2 had bank details changed (Ray Castillo, Darnell Brooks). Both were called and paid the same day |
| **Data exposed** | Full bank details of 9 owner-operators were viewed. Names and contact details of all 40 owner-operators were exported |
| **Operations** | No disruption to dispatch, billing or driver pay |
| **Accounts** | 1 account compromised (Dana Reyes). No other accounts were targeted |

## Why it happened

This was not one person's mistake. The email was convincing, and Dana did what the email asked, as many people would. **Four controls that would have stopped it were missing:**

1. **No MFA on the TMS**, so a stolen password was enough.
2. **No follow-up on a phishing report.** Marcus Webb reported the email 21 minutes after it arrived; checking who clicked would have stopped the attack before it started.
3. **No check on bank changes.** The TMS accepted changes with no signed form, no call to the owner-operator and no second approval. This was a known gap: callback verification was recommended in Lone Star's earlier [risk assessment](https://github.com/washburn766/fleet-cybersecurity-risk-assessment) (risk R1) and had not yet been adopted.
4. **No log monitoring.** Every warning sign was recorded. None raised an alert.

## What we have already done

- Held both payments and reissued them to the correct accounts after calling Ray and Darnell at the phone numbers on their signed lease paperwork
- Reset Dana's password, ended her sessions and turned on MFA for her account
- Restored both owner-operators' bank details and contact emails
- Searched all mailboxes for the phishing email and deleted it; blocked the look-alike domain and the attacker's IP addresses
- Notified Bayou Federal Bank's fraud team about the destination account at Nexa Digital Bank
- Notified our cyber insurer and engaged counsel to review notification requirements
- Reported the incident to the FBI's Internet Crime Complaint Center (IC3), as advised by counsel

## Fixes

No waiting period for new bank accounts: delaying an owner-operator's pay after a legitimate change causes friction and turnover. Instead, **every change is verified before it is saved.**

| # | Fix | Closes | NIST CSF 2.0 | Owner | Due | Cost |
|---|---|---|---|---|---|---|
| 1 | **Turn on MFA for every TMS user**, starting with settlements, billing and admins | F1 | PR.AA-03 | IT Manager | 7 days | Included in TMS |
| 2 | **Callback rule for bank changes:** before saving any bank change, settlements calls the owner-operator at the phone number **on the signed lease paperwork**, never a number from the request or the TMS profile | F3 | PR.AA-05 | Controller | 14 days | Staff time |
| 3 | **Second approval for bank changes:** a second person (Controller or the other clerk) approves every bank change in the TMS, and the signed form must be attached before the change can be saved | F3, F7 | PR.AA-05 | Controller / IT | 30 days | Included in TMS (approval workflow) |
| 4 | **Protect the warning email:** contact email and phone changes also need a callback, and the "bank info changed" notice goes to **both** the old and new email | F4 | PR.AA-05 | IT Manager | 30 days | Vendor setting |
| 5 | **Phishing report playbook:** within 1 hour of any report, IT searches who received and clicked the email, deletes it from all mailboxes and resets passwords for anyone who clicked | F2 | RS.MA-01, RS.AN-03 | IT technician | 14 days | Staff time |
| 6 | **Turn on the detection rules below**, using TMS and Microsoft 365 built-in alerts where available, and run the remaining SQL checks every Monday before the settlement run | F6 | DE.CM-03, DE.AE-02, DE.AE-03 | IT Manager | 30 days | Staff time |
| 7 | **Limit when bank details can be edited:** office network and business hours only | F7 | PR.AA-05 | IT Manager | 60 days | Vendor setting |
| 8 | **Keep logs for 1 year** and export them weekly so investigations are possible | F6 | PR.PS-04 | IT Manager | 60 days | Low |
| 9 | **Phishing training using this real example**, for all office staff | F1, F2 | PR.AT-01 | IT Manager | 60 days | Low |
| 10 | **Get quotes for an outside security monitoring service (MSSP)** to watch logs around the clock | F6 | DE.CM-03 | Owner / IT Manager | 90 days | Subscription |
| 11 | **Add a payment-fraud playbook** to the [ransomware incident response plan](https://github.com/washburn766/ransomware-incident-response-plan) | All | ID.IM-04 | IT Manager | 90 days | Staff time |

## Detection rules

Each rule comes from a query in [02-investigation-queries.sql](02-investigation-queries.sql) that found this attack. Every rule would have caught this attack days before Monday's settlement run, and Rule A7 would have stopped it **before the attacker ever logged in**.

| # | Alert when... | Based on | Would have fired | Sent to |
|---|---|---|---|---|
| A1 | A login comes from outside Texas or from a hosting/VPN provider | Q3, Q4 | Wed 2:10 AM | IT Manager (text) |
| A2 | Someone who does not work nights or weekends logs in before 6 AM or after 7 PM | Q6 | Wed 2:10 AM | IT Manager |
| A3 | The same account logs in from two states within 12 hours | Q7 | Wed 7:25 AM | IT Manager (text) |
| A4 | A bank change is saved without the signed form attached | Q10 | Wed 2:27 AM | Controller and IT Manager (text) |
| A5 | A contact email changes within 24 hours before a bank change on the same record | Q12 | Wed 2:27 AM | Controller |
| A6 | One user views 3 or more owner-operators' bank details in an hour | Q13 | Wed 2:15 AM | IT Manager |
| A7 | Someone reports a phishing email (start the playbook in Fix 5) | Q18 | **Tue 11:02 AM** | IT technician |

## Owner-operator communication

**All 40 owner-operators** get a warning, because the attacker has their contact details and may try to trick them next. Settlements calls each one, then follows up by text:

> Lone Star Settlements here. Last week a criminal got into our settlements system and tried to redirect two drivers' pay. We caught it and everyone was paid on time. They may contact you pretending to be us. **Lone Star will never ask you to confirm or change bank details by email, text or a link.** Any change needs a signed form, and we will always call you at the number on your lease paperwork to confirm. Questions: call [Controller] at [phone].

**The 9 owner-operators whose bank details were viewed** also get a personal call explaining that their bank details were seen, with a suggestion to watch their accounts and to contact their bank about extra protection. Counsel decides whether any written legal notice is required.

*Next steps: track the 11 fixes weekly until closed, and rerun this investigation's queries 30 days after Fix 6 to confirm the alerts work.*
