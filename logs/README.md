# Logs: the evidence

> **Disclaimer:** All log records are fictional, generated for this portfolio project. IP addresses use the ranges reserved for documentation (198.51.100.0/24 and 203.0.113.0/24, RFC 5737) and every domain ends in `.example`, so nothing here points to a real person, company or server.

Review window: **Tuesday, October 13 to Monday, October 19, 2026.** All times are **US Central (Houston)**.

| File | Rows | Source |
|---|---|---|
| `tms_logins.csv` | 171 | TMS authentication log |
| `tms_audit.csv` | 499 | TMS audit trail (record views and changes) |
| `email_gateway.csv` | 243 | Microsoft 365 message trace, URL clicks and user reports |

Most rows are normal work: dispatchers updating loads, billing creating invoices, settlements editing deductions. That is deliberate. Finding the attack means separating it from a week of ordinary activity, including a night dispatcher who logs in at 2 AM every night for good reason.

## How to load the logs

**Option A: DB Browser for SQLite (no coding)**

1. Download and install DB Browser for SQLite (free): sqlitebrowser.org
2. **File > New Database**, save it as `lone_star_logs.db`. Close the "Edit table definition" window that opens.
3. **File > Import > Table from CSV file**, choose `tms_logins.csv`. Check **Column names in first line**, keep the table name `tms_logins`, click OK.
4. Repeat step 3 for `tms_audit.csv` (table `tms_audit`) and `email_gateway.csv` (table `email_gateway`).
5. **Write Changes**, then open the **Execute SQL** tab and run the queries in [02-investigation-queries.sql](../02-investigation-queries.sql).

**Option B: Python**

```
python3 build_database.py
```

This creates `lone_star_logs.db` in this folder using only Python's standard library.

## Data dictionary

### tms_logins

| Column | Meaning |
|---|---|
| `event_id` | Unique ID for the row |
| `timestamp` | Date and time of the login attempt |
| `username` | Username entered |
| `result` | `SUCCESS` or `FAILURE` |
| `failure_reason` | Why a failed login failed |
| `source_ip` | IP address the login came from |
| `ip_city`, `ip_region`, `ip_country` | Location of the IP address |
| `ip_org` | Internet provider or hosting company that owns the IP address |
| `user_agent` | Browser and operating system that made the request |
| `session_id` | Session created by a successful login; links to `tms_audit` |

### tms_audit

| Column | Meaning |
|---|---|
| `event_id` | Unique ID for the row |
| `timestamp` | Date and time of the action |
| `username`, `session_id`, `source_ip` | Who did it, in which session, from where |
| `action` | What was done, such as `VIEW_BANK_DETAILS`, `UPDATE`, `EXPORT_REPORT`, `LOAD_UPDATE` |
| `record_type`, `record_id`, `record_name` | What was touched, such as owner-operator `OO-1001` |
| `field`, `old_value`, `new_value` | For changes: which field, and its value before and after. Bank routing and account numbers show **only the last 4 digits** |
| `document_attached` | For bank changes: whether the signed direct-deposit form and voided check were attached (`Yes`/`No`). Lone Star policy requires one for every bank change |

### email_gateway

| Column | Meaning |
|---|---|
| `event_id` | Unique ID for the row |
| `timestamp` | Date and time of the event |
| `event_type` | `inbound_delivered`, `inbound_quarantined`, `outbound_sent`, `url_click` or `user_reported_phish` |
| `sender`, `recipient`, `subject` | The email's sender, recipient and subject |
| `url` | Link in the email, or the link clicked |
| `verdict` | What the email filter did, such as `Delivered`, `Quarantined - phishing`, `Allowed` |

## Normal patterns worth knowing

| Who | Normal pattern |
|---|---|
| Office staff | Log in from the Houston office (`198.51.100.10`) on weekdays, roughly 6 AM to 6 PM. Sessions time out, so two or three logins a day is normal |
| Early dispatchers | `tgarza` and `amiller` start around 6 AM, sometimes a few minutes before |
| Remote staff | `cwhite` works from Katy on Tuesdays and Thursdays; `kbaker` from Pasadena on Fridays |
| Night dispatcher | `jortiz` works Sunday to Thursday nights from the office, 9:30 PM to 6:30 AM |
| Weekend dispatcher | `lnguyen` works Saturdays and Sundays from home in Sugar Land |
| IT Manager | `gcole` sometimes checks backups from home in Cypress on weekend evenings |
| TMS notifications | The TMS emails an owner-operator from `noreply@freightcore.example` whenever their direct-deposit details change |
