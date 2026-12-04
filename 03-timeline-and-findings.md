# 03 — Timeline and Findings

> **Disclaimer:** Everything here is fictional: Lone Star Freight Lines, its staff and owner-operators, and every log record. Query numbers (Q1 to Q22) refer to [02-investigation-queries.sql](02-investigation-queries.sql); anyone can rerun them and get the same results.

## Summary

An attacker sent a fake "password expires today" email that imitated Lone Star's TMS vendor. Settlements clerk Dana Reyes entered her password on the fake page. Because the TMS did not require MFA, that password was all the attacker needed. Over two short sessions, the attacker logged in as Dana from a hosting company in Virginia and redirected two owner-operators' direct deposits to a new account at an online bank. To hide the changes, the attacker first changed each owner-operator's contact email so the TMS's "your bank info changed" notice went to the attacker.

The attacker had access for **5 days and 8 hours** before Lone Star found out, and Lone Star found out only because its **bank** flagged the payments. Every warning sign was already in Lone Star's own logs. **No money was lost**: the Controller held both payments ($8,088.65), and both owner-operators were paid the same day.

## Timeline

All times US Central, October 2026. "Evidence" gives the log source and the query that finds it.

| When | What happened | Evidence |
|---|---|---|
| **Tue 13, 10:41 AM** | Phishing email "Action required: your Settlements password expires today" arrives for Dana Reyes, Marcus Webb and Kavita Patel (billing). It comes from `freightcore-tms-login.example`, a look-alike of the real vendor domain `freightcore.example`. The email filter delivers it | Email, Q17 |
| **Tue 13, 10:46 AM** | Dana clicks the link, 5½ minutes after it arrives. The fake login page captures her TMS password | Email, Q18 |
| **Tue 13, 11:02 AM** | Marcus reports the email as phishing. **No one checks who else received or clicked it** | Email, Q18 |
| **Wed 14, 2:09 AM** | Failed login as `dana.reyes` (wrong username format) from 203.0.113.45, a hosting provider in Ashburn, VA, using a Linux Firefox browser Dana has never used | Logins, Q3 |
| **Wed 14, 2:10 AM** | Successful login as `dreyes` from the same IP. **The attacker is in** | Logins, Q3, Q6 |
| **Wed 14, 2:12 AM** | Attacker opens the Owner-Operator Roster report | Audit, Q8 |
| **Wed 14, 2:13–2:23 AM** | Attacker views the bank details of **9 owner-operators** in 10 minutes. Dana's normal pattern is 0 to 3 views a day, during office hours | Audit, Q13, Q16 |
| **Wed 14, 2:26 AM** | Ray Castillo's contact email changed to `ray.castillo.pay@securemail.example` | Audit, Q12 |
| **Wed 14, 2:27 AM** | Ray Castillo's direct deposit changed to **Nexa Digital Bank** (routing ending 7731). **No signed form attached** | Audit, Q10 |
| **Wed 14, 2:28 AM** | The TMS emails the "direct deposit updated" notice to the attacker's new address, not to Ray | Email, Q19 |
| **Wed 14, 2:38 AM** | Attacker **exports the Owner-Operator Roster** (all 40 owner-operators) | Audit, Q14 |
| **Wed 14, 7:25 AM** | The real Dana logs in from the Houston office, as normal | Logins, Q7 |
| **Thu 15, 2:23 PM** | *For comparison:* Marcus makes a **legitimate** bank change for Luis Ortega, with the signed form and voided check attached, from the office | Audit, Q9 |
| **Fri 16, 7:30 AM** | Dana logs in from the Houston office | Logins, Q7 |
| **Fri 16, 10:04 AM** | Attacker logs in as Dana from 203.0.113.88 (same hosting provider) **while Dana is working in Houston**. Houston to Ashburn is about 1,200 miles; the logins are 2.6 hours apart | Logins, Q7 |
| **Fri 16, 10:05–10:07 AM** | Attacker checks that Ray's change is still in place, then views Darnell Brooks's bank details | Audit, Q8 |
| **Fri 16, 10:09–10:10 AM** | Same pattern for Darnell Brooks: contact email changed, then direct deposit changed to **Nexa Digital Bank, the same routing number ending 7731**. No form attached. The TMS notice goes to the attacker | Audit, Q10–Q12; Email, Q19 |
| **Mon 19, 8:06–8:55 AM** | Week 42 settlement batch created (40 payments, $139,210.88), approved and sent to Bayou Federal Bank | Audit, Q20 |
| **Mon 19, ~10:40 AM** | Bayou Federal Bank's fraud team calls the Controller: two payments are going to recently opened accounts that have never received a Lone Star payment | Controller's notes |
| **Mon 19, 10:52–10:53 AM** | Controller **holds both payments**: Ray Castillo $4,212.55 and Darnell Brooks $3,876.10 | Audit, Q20, Q21 |
| **Mon 19, 11:14–11:21 AM** | IT Manager resets Dana's password, ends all her sessions and turns on MFA for her account | Audit, Q22 |
| **Mon 19, afternoon** | Settlements calls Ray and Darnell at the phone numbers on their signed lease paperwork, confirms their real bank details and **pays both the same day**. Their contact emails and bank details are restored | Response notes |

## How the attacker was found in the logs

Each of the three red flags in this investigation found the attacker on its own, and the queries narrowed a week of normal activity down to the attacker's sessions:

| Red flag | Raw results | After triage | How triage worked |
|---|---|---|---|
| **Odd-hour login** (Q5, Q6) | 16 logins from 5 users | **1 login** | Removed the night dispatcher, early-shift dispatchers starting a few minutes before 6 AM, and the IT Manager's backup check from his known home IP |
| **Out-of-area login** (Q3, Q4) | 3 attempts | **3 attempts, all the attacker** | No Lone Star employee works outside Texas. The provider was a hosting company, not a home or mobile ISP |
| **Same person in two places** (Q7) | 4 pairs | **4 pairs, all Dana's account** | Two pairs are physically impossible (Houston and Virginia 2.6 and 1.7 hours apart) |
| **Bank change without the form** (Q10) | 2 changes | **2 changes, both attacker** | The only legitimate change that week had the form attached |

## Findings

| # | Finding | Severity | Evidence |
|---|---|---|---|
| **F1** | **A password alone was enough to get into the TMS.** MFA was available in the TMS but not turned on. Once the phishing page captured Dana's password, nothing else stood in the way | High | Q3, Q8 |
| **F2** | **A phishing report was not followed up.** Marcus reported the email 21 minutes after it arrived. A 5-minute search of the email logs would have shown that Dana clicked the link, and her password could have been reset that morning, before the attacker ever logged in | High | Q18 |
| **F3** | **Bank changes could be made without the required form or a call to the owner-operator.** Policy requires a signed form and voided check, but the TMS accepted changes with no document. Callback verification, recommended in the [fleet risk assessment](https://github.com/washburn766/fleet-cybersecurity-risk-assessment) (risk R1), had not been put in place | High | Q9, Q10 |
| **F4** | **The attacker defeated the TMS's built-in warning** by changing each owner-operator's contact email one minute before changing the bank details, so the "your bank info changed" notice went to the attacker | Medium | Q12, Q19 |
| **F5** | **Owner-operator data was exposed.** The attacker viewed the full bank details of 9 owner-operators and exported a roster of all 40 (names and contact details). Counsel must decide what notices are required | High | Q14, Q16 |
| **F6** | **No one was watching the logs.** Every signal above sat in Lone Star's own logs for up to 5 days. Detection came from the bank, which is luck, not a control | High | All |
| **F7** | **Settlements users can view and change bank details for every owner-operator, at any hour, from anywhere.** No restriction by time, location or approval for a second person | Medium | Q8, Q13 |

## What went right

- **Marcus recognized and reported the phishing email.** The reporting habit works; the follow-up step was missing.
- **The bank's fraud monitoring worked**, and the Controller acted within minutes.
- **The legitimate process works.** Marcus's change for Luis Ortega, with the form attached, is the model to enforce.
- **The TMS kept a detailed audit trail** with old and new values, which made this investigation possible.
- **No owner-operator went unpaid.** Both were paid the same day, with a phone call explaining what happened.

*Next: [04-incident-report.md](04-incident-report.md), the one-page summary and fixes.*
