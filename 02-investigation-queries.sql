-- 02 — Investigation Queries
-- Lone Star Freight Lines settlements redirection (fictional)
--
-- Load the logs first (see logs/README.md), then run these one at a time in
-- DB Browser for SQLite (Execute SQL tab) or the sqlite3 command line.
-- Each query is numbered and says what it is looking for and why.
-- Results are summarized in 03-timeline-and-findings.md.
--
-- Disclaimer: all data is fictional. IPs are documentation ranges (RFC 5737);
-- domains end in .example.


-- =====================================================================
-- STEP 1: KNOW THE DATA
-- =====================================================================

-- Q1. How much data is there, and what time range does it cover?
SELECT 'tms_logins' AS source, COUNT(*) AS rows, MIN(timestamp) AS first_event, MAX(timestamp) AS last_event FROM tms_logins
UNION ALL
SELECT 'tms_audit', COUNT(*), MIN(timestamp), MAX(timestamp) FROM tms_audit
UNION ALL
SELECT 'email_gateway', COUNT(*), MIN(timestamp), MAX(timestamp) FROM email_gateway;

-- Q2. Baseline: where do logins normally come from?
-- Office staff should come from the Houston office IP; a few remote staff from Houston-area ISPs.
SELECT ip_org, ip_city, ip_region, COUNT(*) AS logins, COUNT(DISTINCT username) AS users
FROM tms_logins
GROUP BY ip_org, ip_city, ip_region
ORDER BY logins DESC;


-- =====================================================================
-- STEP 2: RED FLAG 1 — LOGINS FROM OUTSIDE THE AREA
-- =====================================================================

-- Q3. Any login attempt from outside Texas.
-- Lone Star has no staff outside the Houston area.
SELECT timestamp, username, result, failure_reason, source_ip, ip_city, ip_region, ip_org, user_agent
FROM tms_logins
WHERE ip_region <> 'TX'
ORDER BY timestamp;

-- Q4. Which users logged in from more than one internet provider?
-- Remote workers will show up here legitimately. A hosting provider should not.
SELECT username, COUNT(DISTINCT ip_org) AS providers, GROUP_CONCAT(DISTINCT ip_org) AS provider_list
FROM tms_logins
WHERE result = 'SUCCESS'
GROUP BY username
HAVING COUNT(DISTINCT ip_org) > 1;


-- =====================================================================
-- STEP 3: RED FLAG 2 — LOGINS AT ODD HOURS
-- =====================================================================

-- Q5. Successful logins before 6 AM or after 7 PM.
-- Expect noise: the night dispatcher, early-shift dispatchers, IT working from home.
SELECT username, COUNT(*) AS odd_hour_logins, MIN(timestamp) AS first_seen,
       GROUP_CONCAT(DISTINCT ip_city) AS cities
FROM tms_logins
WHERE result = 'SUCCESS'
  AND (time(timestamp) < '06:00:00' OR time(timestamp) > '19:00:00')
GROUP BY username
ORDER BY odd_hour_logins DESC;

-- Q6. Triage: odd-hour logins by people who do NOT work nights or weekends.
-- jortiz (night dispatcher) and lnguyen (weekend dispatcher) are expected.
-- Logins in the 5 o'clock hour by early-shift dispatchers are expected.
-- gcole's Saturday-night backup check is from his known home IP.
SELECT timestamp, username, source_ip, ip_city, ip_region, ip_org
FROM tms_logins
WHERE result = 'SUCCESS'
  AND (time(timestamp) < '06:00:00' OR time(timestamp) > '19:00:00')
  AND username NOT IN ('jortiz', 'lnguyen')
  AND NOT (username IN ('tgarza', 'amiller') AND time(timestamp) >= '05:00:00')
  AND NOT (username = 'gcole' AND source_ip = '198.51.100.91')
ORDER BY timestamp;


-- =====================================================================
-- STEP 4: THE SAME PERSON IN TWO PLACES ("IMPOSSIBLE TRAVEL")
-- =====================================================================

-- Q7. The same account logging in from two different states within 12 hours.
-- Houston to Ashburn, VA is about 1,200 miles.
SELECT a.username,
       a.timestamp AS login_1, a.ip_city AS city_1, a.ip_region AS state_1,
       b.timestamp AS login_2, b.ip_city AS city_2, b.ip_region AS state_2,
       ROUND((julianday(b.timestamp) - julianday(a.timestamp)) * 24, 1) AS hours_apart
FROM tms_logins a
JOIN tms_logins b
  ON a.username = b.username
 AND b.timestamp > a.timestamp
 AND a.ip_region <> b.ip_region
 AND (julianday(b.timestamp) - julianday(a.timestamp)) * 24 <= 12
WHERE a.result = 'SUCCESS' AND b.result = 'SUCCESS'
ORDER BY a.timestamp;


-- =====================================================================
-- STEP 5: WHAT DID THE ATTACKER DO?
-- =====================================================================

-- Q8. Every action taken in sessions that started from the hosting provider.
SELECT au.timestamp, au.session_id, au.source_ip, au.action, au.record_id, au.record_name,
       au.field, au.old_value, au.new_value, au.document_attached
FROM tms_audit au
JOIN tms_logins l ON au.session_id = l.session_id
WHERE l.ip_org LIKE '%hosting%'
ORDER BY au.timestamp;


-- =====================================================================
-- STEP 6: RED FLAG 3 — BANK DETAIL CHANGES
-- =====================================================================

-- Q9. Every change to bank details or contact email, with or without the required form.
SELECT timestamp, username, source_ip, record_id, record_name, field, old_value, new_value, document_attached
FROM tms_audit
WHERE field LIKE 'bank_%' OR field = 'contact_email'
ORDER BY timestamp;

-- Q10. Bank changes made WITHOUT the signed direct-deposit form and voided check.
-- Lone Star policy requires the form for every bank change. This becomes an alert rule.
SELECT timestamp, username, source_ip, record_id, record_name, new_value AS new_bank
FROM tms_audit
WHERE field = 'bank_name' AND document_attached = 'No'
ORDER BY timestamp;

-- Q11. Are payments being redirected to the same destination?
-- Two unrelated owner-operators switching to the same bank and routing number
-- in the same week is a strong sign of one attacker.
SELECT new_value AS new_routing_last4, COUNT(DISTINCT record_id) AS owner_operators,
       GROUP_CONCAT(record_name, ', ') AS names
FROM tms_audit
WHERE field = 'bank_routing_last4'
GROUP BY new_value
HAVING COUNT(DISTINCT record_id) > 1;

-- Q12. Was a contact email changed shortly before a bank change on the same record?
-- Changing the email first sends the TMS "your bank info changed" notice to the attacker.
SELECT e.record_id, e.record_name,
       e.timestamp AS email_changed, e.new_value AS new_email,
       b.timestamp AS bank_changed,
       ROUND((julianday(b.timestamp) - julianday(e.timestamp)) * 24 * 60, 1) AS minutes_between
FROM tms_audit e
JOIN tms_audit b
  ON e.record_id = b.record_id
 AND b.field = 'bank_name'
 AND b.timestamp > e.timestamp
 AND (julianday(b.timestamp) - julianday(e.timestamp)) * 24 <= 24
WHERE e.field = 'contact_email';


-- =====================================================================
-- STEP 7: SCOPE — WHAT ELSE WAS TOUCHED?
-- =====================================================================

-- Q13. Bank detail views per user per hour. A burst means someone is shopping for targets.
SELECT username, strftime('%Y-%m-%d %H:00', timestamp) AS hour, COUNT(*) AS bank_views,
       GROUP_CONCAT(DISTINCT source_ip) AS ips
FROM tms_audit
WHERE action = 'VIEW_BANK_DETAILS'
GROUP BY username, hour
HAVING COUNT(*) >= 3
ORDER BY bank_views DESC;

-- Q14. All data exports. Routine finance exports happen; check who, when and from where.
SELECT timestamp, username, source_ip, record_name, new_value AS rows_exported
FROM tms_audit
WHERE action = 'EXPORT_REPORT'
ORDER BY timestamp;

-- Q15. Did the attacker's IP addresses try any other accounts?
SELECT timestamp, username, result, failure_reason, source_ip
FROM tms_logins
WHERE source_ip IN (SELECT DISTINCT source_ip FROM tms_logins WHERE ip_org LIKE '%hosting%')
ORDER BY timestamp;

-- Q16. Which owner-operator records did the attacker open? (Their bank details were exposed.)
SELECT DISTINCT au.record_id, au.record_name
FROM tms_audit au
JOIN tms_logins l ON au.session_id = l.session_id
WHERE l.ip_org LIKE '%hosting%' AND au.record_type = 'owner_operator'
ORDER BY au.record_id;


-- =====================================================================
-- STEP 8: HOW DID THE ATTACKER GET THE PASSWORD?
-- =====================================================================

-- Q17. Senders that imitate the TMS vendor (FreightCore) but are not its real domain.
SELECT timestamp, event_type, sender, recipient, subject, url, verdict
FROM email_gateway
WHERE sender LIKE '%freightcore%'
  AND sender NOT LIKE '%@freightcore.example%'
ORDER BY timestamp;

-- Q18. Who received the phishing email, who clicked, who reported it?
SELECT recipient,
       SUM(event_type = 'inbound_delivered') AS received,
       SUM(event_type = 'url_click') AS clicked,
       SUM(event_type = 'user_reported_phish') AS reported
FROM email_gateway
WHERE sender LIKE '%freightcore-tms-login%'
GROUP BY recipient;

-- Q19. Where did the TMS send "direct deposit updated" notices?
-- Notices to addresses that are not the owner-operator's normal domain went to the attacker.
SELECT timestamp, recipient, subject
FROM email_gateway
WHERE sender = 'noreply@freightcore.example' AND event_type = 'outbound_sent'
ORDER BY timestamp;


-- =====================================================================
-- STEP 9: THE MONEY
-- =====================================================================

-- Q20. Monday's settlement run and the payments held after the bank's call.
SELECT timestamp, username, action, record_id, record_name, old_value, new_value
FROM tms_audit
WHERE action IN ('SETTLEMENT_BATCH_CREATE', 'SETTLEMENT_BATCH_APPROVE', 'ACH_FILE_SEND', 'PAYMENT_HOLD')
ORDER BY timestamp;

-- Q21. Total amount the attacker tried to redirect.
SELECT COUNT(*) AS payments_held, SUM(CAST(old_value AS REAL)) AS total_held
FROM tms_audit
WHERE action = 'PAYMENT_HOLD';


-- =====================================================================
-- STEP 10: ONE TIMELINE ACROSS ALL THREE SOURCES
-- =====================================================================

-- Q22. Every attack-related event, in order.
SELECT timestamp, 'email' AS source, event_type AS event, recipient AS who, subject AS detail
FROM email_gateway
WHERE sender LIKE '%freightcore-tms-login%'
   OR (sender = 'noreply@freightcore.example' AND recipient LIKE '%securemail%')
UNION ALL
SELECT timestamp, 'login', result, username, source_ip || ' ' || ip_city || ', ' || ip_region
FROM tms_logins
WHERE ip_org LIKE '%hosting%'
UNION ALL
SELECT au.timestamp, 'tms activity', au.action, au.record_name,
       COALESCE(NULLIF(au.field, ''), '') || CASE WHEN au.new_value <> '' THEN ' -> ' || au.new_value ELSE '' END
FROM tms_audit au
JOIN tms_logins l ON au.session_id = l.session_id
WHERE l.ip_org LIKE '%hosting%'
UNION ALL
SELECT timestamp, 'response', action, username, record_name || ' ' || new_value
FROM tms_audit
WHERE action IN ('ACH_FILE_SEND', 'PAYMENT_HOLD', 'USER_PASSWORD_RESET', 'USER_SESSIONS_REVOKE', 'USER_MFA_ENROLL')
ORDER BY timestamp;
