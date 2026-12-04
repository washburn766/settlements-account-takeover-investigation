"""Load the three Lone Star log files into one SQLite database for investigation.

Usage (from this folder):  python3 build_database.py
Creates lone_star_logs.db, which opens in DB Browser for SQLite or the sqlite3 command line.
Uses only the Python standard library.
"""
import csv
import os
import sqlite3

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "lone_star_logs.db")

TABLES = {
    "tms_logins": "tms_logins.csv",
    "tms_audit": "tms_audit.csv",
    "email_gateway": "email_gateway.csv",
}

if os.path.exists(DB):
    os.remove(DB)
con = sqlite3.connect(DB)
for table, filename in TABLES.items():
    with open(os.path.join(HERE, filename), newline="") as f:
        reader = csv.reader(f)
        cols = next(reader)
        rows = list(reader)
    con.execute(f"CREATE TABLE {table} ({', '.join(f'{c} TEXT' for c in cols)})")
    con.executemany(f"INSERT INTO {table} VALUES ({', '.join('?' for _ in cols)})", rows)
    print(f"{table}: {len(rows)} rows")
con.commit()
con.close()
print(f"Created {DB}")
