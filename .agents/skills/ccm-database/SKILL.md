---
name: ccm-database
description: Single source of truth for the CcmFnbDB database (SQL Server, version 2) of the customer care management system - tables, columns, constraints, views, stored procedures, triggers, error codes 50002-50059, the AUDIT_LOG, the local province/ward catalogue, and how to run the 11 SQL files. Read this skill before writing or changing any SQL, repository, Service, controller or screen that touches data - customers, contacts, care, feedback, chat, portal accounts, employees, accounts, dashboard, reports. Read it even when you think you already know the schema, because the DB ships with business logic that outside code must not reimplement.
---

# Database CcmFnbDB (version 2)

The database already holds the business logic: a trigger computes contract value and ranks
customers, procedures validate status, views feed the dashboard. The web app (the Services
layer) only **calls into** it and never reimplements it. Writing it twice would drift, and
this project is graded on the database being genuinely used.

Per-table, per-view, per-procedure and per-trigger detail lives in `references/schema.md`.
Read it before writing a query. Below are the easiest mistakes.

## Important rules

1. **Never write `CONTRACT.TotalValue`.** The trigger `trg_ContractDetail_UpdateTotal` computes it from `CONTRACT_DETAIL`.
2. **Never write `CUSTOMER.Tier`.** The trigger `trg_Contract_UpdateTier` ranks it (>=100m Diamond, >=50m Gold, >=20m Silver, else Standard; only "Active" and "Expired" contracts count). Customer forms and Services must not accept this field.
3. **Change a contract only through a procedure:** add with `sp_AddContract`, sign with `sp_SignContract`, renew with `sp_RenewContract`, cancel with `sp_CancelContract`. Never `UPDATE CONTRACT SET Status` directly, because the procedures check whether the current status allows the transition.
4. **Never hard-delete a customer.** Use `sp_SetCustomerStatus` (soft delete, column `IsActive`). `DELETE` is blocked by a trigger while contracts remain (error 50005).
5. **Feedback:** assign with `sp_AssignFeedback`, change status with `sp_UpdateFeedbackStatus`. `ResolvedDate` is filled by a trigger; do not send it.
6. **Dashboard and lists read from views** (`vw_*`) or `sp_DashboardSummary`. To sort, add `ORDER BY` to the calling SELECT (a view is not sorted on its own).
7. **Audit log:** the triggers that write `AUDIT_LOG` read the actor from `SESSION_CONTEXT('EmployeeID')`. Every pooled connection must run `EXEC sp_set_session_context N'EmployeeID', <employeeID>` **before** any other statement, otherwise the log records `EmployeeID = NULL`. Concrete recipe in the `ccm-mvc-architecture` skill.
8. **`sp_ExpireContracts` does not run by itself.** SQL Server Express and the container have no SQL Agent. The web app must call it periodically from a `BackgroundService` (at start-up and once a day), otherwise an overdue contract still shows as "Active".

## Two error shapes for one rule

The "feedback must have an assignee" rule exists in two places and yields two different codes:

- Calling `sp_UpdateFeedbackStatus` before assigning: error **50004** (a clear English message).
- `INSERT` or `UPDATE` straight into `FEEDBACK` violating `CHK_Feedback_Assignee`: error **547** (a generic CHECK message).

So the Services layer should use the procedure to change status, and for error 547 it should
read the constraint name from the message (for example `CHK_Feedback_Assignee`,
`CHK_Customer_Business`, `CHK_Care_SatisfactionScore`) to return the right message instead of a
vague one.

## Valid values (CHECK constraints)

Use the exact spelling:

- `Gender`: Male | Female | Other
- `EMPLOYEE.Position`: Manager | Staff (each department has at most 1 manager)
- `CUSTOMER.CustomerType`: Individual | Business (a business must have `Gender` and `DateOfBirth` NULL)
- `Tier`: Standard | Silver | Gold | Diamond
- `PRODUCT_SERVICE.ProductType`: Product | Service
- `CONTRACT.Status`: Active | Expired | Cancelled | Pending
- `CONTACT.Channel`: Phone | Email | Zalo | InPerson | Other
- `CARE.CareType`: Renewal | Upsell | Birthday | Survey | RenewalReminder | Other. `SatisfactionScore` (1-5) only when CareType = Survey. `NextAppointmentDate >= CareDate`.
- `FEEDBACK.FeedbackType`: Complaint | Suggestion | GeneralFeedback | Compliment. `Priority`: 1 High, 2 Medium, 3 Low. `FeedbackStatus`: New | InProgress | Resolved | Closed.
- `ACCOUNT.Role`: Manager | Sales | Support
- `SETTINGS.SettingKey`: Language | Theme. `SettingValue` must match the key (`Language`: vi | en;
  `Theme`: light | dark). `EmployeeID IS NULL` is the system default and `UQ_Settings_Scope` allows
  one row per (key, scope). Read them through `vw_SystemSettings` / `vw_EffectiveSettings` - the
  "a personal row beats the system default" rule lives in the view, never in C#.
- A customer must have at least an email or a phone number; a phone number is digits only, 9-11 long; an email must look like `x@y.z`.

Keep these lists in **one** place in code (a constant or enum shared by validation and
dropdowns) instead of scattering string literals.

## Running the database

Eleven files in `database/`, run in order against the database `CcmFnbDB`. File `01` **drops and
recreates** the database, so old data is lost. Files `04`, `05` and `11` are safe to run again on an
existing database.

| Order | File | Purpose |
|---|---|---|
| 1 | `01_CreateTables.sql` | Create `CcmFnbDB`, tables, indexes, roles |
| 2 | `02_Function_View_Proc_Trigger.sql` | Functions, views, procedures, triggers (runs before the data so the triggers compute) |
| 3 | `03_SampleData.sql` | F&B sample data, dates relative to today |
| 4 | `04_CreateAppUser.sql` | The `app_ccm` login for the web app (`APP_PASSWORD` variable) |
| 5 | `05_AddressData.sql` | Province/ward catalogue (safe to rerun) |
| 6 | `06_PortalChat.sql` | Conversations, messages, chat policies, chat jobs |
| 7 | `07_CareEnhancement.sql` | Surveys, health snapshots, feedback history steps, care rules |
| 8 | `08_CareOperations.sql` | Care operations procedures |
| 9 | `09_GlobalSearch.sql` | `sp_GlobalSearch` |
| 10 | `10_WorkingHoursSla.sql` | `WORKING_HOUR`, `HOLIDAY`, SLA policy, working-hour arithmetic |
| 11 | `11_CustomerRegistration.sql` | Self-registration and approval of portal accounts |

With `sqlcmd` these flags are mandatory; without them it fails:

```bash
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i database/01_CreateTables.sql
```

`-I` enables QUOTED_IDENTIFIER (needed by the filtered index), `-f 65001` reads UTF-8 correctly,
`-b` stops on the first error. On a SQL login add `-C` to trust the dev certificate. File 04 adds
`-v APP_PASSWORD="..."` (a strong password without a single quote).

## Sample data

8 employees, 8 accounts (password `123456`): `john` and `susan` (Manager), `mary` and `kevin`
(Sales), `david`, `helen`, `peter`, `linda` (Support). The hashes in the DB are SHA2-256 for demo; see
the `ccm-auth-security` skill for how to verify them and move to `PasswordHasher`.

The F&B context is "Quán ăn Phố Xanh" (TP.HCM): 12 individual customers, 19 contacts, 12 care tasks
(+5 generated by the rules), 9 feedback rows with 26 handling-history rows, 3 portal accounts (1
waiting for approval), 10 FAQ and 2 unanswered questions, 3 conversations with 7 messages.

Business rows (customer names, addresses, notes, feedback text) are **Vietnamese** with the accents
in place; coded values, usernames, e-mails, phone numbers and the stored values of every
status/type stay English (`ccm-language`). `SETTINGS` is seeded with the system rows.

## When the schema must change

Edit the files in `database/`, run all eleven again, then regenerate `references/schema.md`
(the tables/columns/views/procedures/triggers part is generated from the live DB) and update
`docs/design.md` if it is affected. Never change the schema from application code or an EF Core
migration (this project is database-first).

For a new administrative data refresh, do **not** edit `05_AddressData.sql` by hand. Run
`database/address/update-address-data.ps1` (it downloads the source once and regenerates the SQL),
then commit both `vn-provinces.json` and `05_AddressData.sql`.
