# ResidenceHub

A MySQL database for managing events and equipment in university residences. It tracks who organizes, registers for, attends and reviews each event, and what equipment each event needs.

I built this as a project for a database programming class. All people in the demo data are fictional.

## Features

- **10 related tables** with primary, foreign, unique and check constraints
- **6 triggers** that validate event capacity, equipment requests and check-ins, and record registration changes
- **2 stored procedures** for registration and check-in; registration uses a transaction and row lock to prevent overbooking
- **3 views** for event activity, student participation and equipment demand
- **15 analytical queries** using joins, subqueries, grouping, functions and `EXPLAIN`

## Database diagram

```mermaid
erDiagram
    residences ||--o{ students : houses
    residences ||--o{ venues : contains
    venues ||--o{ events : hosts
    students ||--o{ events : organizes
    students ||--o{ registrations : makes
    events ||--o{ registrations : receives
    registrations ||--o| attendance : "checked in as"
    attendance ||--o| feedback : "reviewed in"
    events ||--o{ event_equipment : reserves
    equipment ||--o{ event_equipment : "reserved in"
    events ||--o{ registration_audit : logs
    students ||--o{ registration_audit : logs
```

A student needs a registration to check in, and a check-in to leave feedback.

## Getting started

You need MySQL 8.0.16+ or MariaDB 10.5+. Tested on MySQL 8.0.46 and MariaDB 10.11.

> **Warning:** the script deletes and recreates the `residencehub_project` database.

From the project folder, in a terminal or Command Prompt:

```
mysql -u root -p -t < run_all.sql
```

In PowerShell, which does not support `<`:

```
cmd /c "mysql -u root -p -t < run_all.sql"
```

In MySQL Workbench, open and run the files in `sql/` in order, from `01` to `06`.

## Project structure

| File | Contents |
| --- | --- |
| `run_all.sql` | Runs every script in order |
| `sql/01_schema.sql` | Database, tables and indexes |
| `sql/02_triggers_procedures.sql` | Triggers and stored procedures |
| `sql/03_views.sql` | Reporting views |
| `sql/04_seed_data.sql` | Demo data |
| `sql/05_queries.sql` | Analytical queries Q01 to Q15 |
| `sql/06_demo_tests.sql` | Data changes, procedures, audit trail and integrity checks |

## Example results

Attendance and ratings for completed events (Q09):

| event_id | title | confirmed_registrations | checked_in_count | attendance_pct | average_rating |
| --- | --- | --- | --- | --- | --- |
| 204 | Fitness Challenge | 6 | 5 | 83.3 | 4.50 |
| 205 | Trivia Night | 5 | 4 | 80.0 | 4.50 |
| 201 | Ping Pong Tournament | 8 | 6 | 75.0 | 4.50 |
| 202 | Movie Night | 7 | 5 | 71.4 | 4.00 |
| 203 | Study Skills Workshop | 6 | 4 | 66.7 | 4.33 |


Average attendance per completed event, by residence (Q07):

| residence_name | completed_events | avg_attendance_per_event |
| --- | --- | --- |
| South Hall | 2 | 5.00 |
| Lakeside House | 1 | 5.00 |
| North Hall | 2 | 4.50 |


Register a student for an upcoming event:

```sql
CALL sp_register_student(207, 102);
```

The procedure rejects full, past or cancelled events, inactive students and duplicate registrations. A student who cancelled can register again.

## Known limitations

- Two events can be booked in the same venue at the same time.
- Equipment is checked against total stock for each event, not across overlapping events.
- Check-in does not verify the event's status or date.
- The seat limit is enforced by `sp_register_student`, so a direct `INSERT` into `registrations` bypasses it.
- Venue capacity and equipment stock can be lowered below what is already booked.
