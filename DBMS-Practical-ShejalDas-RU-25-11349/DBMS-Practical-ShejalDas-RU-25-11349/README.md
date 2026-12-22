# DBMS Practical Assignment

- **Name:** Shejal Das
- **Roll Number:** RU-25-11349
- **Course:** B.Tech CSE (Data Science)
- **Database platform:** MySQL 8.0 (8.0.31 or later), MySQL Workbench 8.0

> The assignment sheet lists PostgreSQL. These practicals are implemented in MySQL 8.0.

## Attempted questions

| Unit | Questions | Topics |
|------|-----------|--------|
| 1 | 1.2, 1.3 | Clinic database design; DBMS selection case study |
| 2 | 2.2, 2.3 | Keys and integrity constraints; relational algebra |
| 3 | 3.2, 3.3 | Retail analytics; views, indexes, set operators, transactions |
| 4 | 4.2, 4.3 | Normalization; schedules and concurrency control |
| 5 | 5.2, 5.3 | Audit triggers and roles; backup, restore and MongoDB mapping |

## Repository structure

```
DBMS-Practical-ShejalDas-RU-25-11349/
├── README.md
├── Unit_1/  Unit_1_Q1_2.sql, Unit_1_Q1_3.sql, outputs/
├── Unit_2/  Unit_2_Q2_2.sql, Unit_2_Q2_3.sql, outputs/
├── Unit_3/  Unit_3_Q3_2.sql, Unit_3_Q3_3.sql, outputs/
├── Unit_4/  Unit_4_Q4_2.sql, Unit_4_Q4_3.sql, outputs/
└── Unit_5/  Unit_5_Q5_2.sql, Unit_5_Q5_3.sql, outputs/
```

## How to run

1. Open MySQL Workbench and connect as `root` (needed to create roles and users).
2. Choose **File > Open SQL Script** and select a file.
3. Click the lightning icon (Execute, Ctrl+Shift+Enter) to run the whole script.
4. Check each result tab and the **Action Output** panel.

Each script creates its own database, so the files can be run in any order and re-run.
**Warning:** a script first drops its own database if it already exists
(`clinic_db`, `store_case_db`, `online_exam_db`, `algebra_db`, `retail_db`,
`library_db`, `normalization_db`, `bank_db`, `audit_db`, `ecommerce_db`,
`ecommerce_restore_db`). Q3.3 and Q5.2 also drop and recreate the demo roles/users.

## Manual steps

- **Q4.3:** optional two-tab locking test (steps at the end of the file).
- **Q5.2:** log in as `demo_manager`, `demo_auditor` and `demo_admin` and run the
  permitted/denied statements (passwords are in the script, for practice only).
- **Q5.3:** run the script, back up and restore using section 3, then run
  `CALL ecommerce_db.verify_restore();`

## MySQL adaptations

| PostgreSQL feature | MySQL 8.0 used here |
|--------------------|---------------------|
| `pg_dump`, `pg_restore` | `mysqldump`, `mysql` client |
| Trigger function + multi-event trigger | Separate `AFTER UPDATE` and `AFTER DELETE` triggers |
| `SERIAL` | `AUTO_INCREMENT` |
| `current_user` in audit | `USER()` (the logged-in user) |

## Screenshots to add in each `outputs/` folder

| Question | Capture |
|----------|---------|
| 1.2 | Data dictionary, DESCRIBE, joined appointment result |
| 1.3 | Inconsistent phone count, role grants, metadata result |
| 2.2 | The four rejected cases |
| 2.3 | Intermediate and final results, especially Q3 to Q5 |
| 3.2 | All analytics results (items 3 to 9) |
| 3.3 | EXPLAIN before/after, set operators, grants, COMMIT and ROLLBACK |
| 4.2 | Anomalies, 3NF tables, lossless-join result |
| 4.3 | Precedence edges before/after, transfer results |
| 5.2 | Audit table and denied-operation errors |
| 5.3 | Backup command, restore command, `verify_restore` output, JSON documents |
