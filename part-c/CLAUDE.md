# CLAUDE.md: מערכת בקרת דיווחי ייצור, בתי צמיחה מי עמי (קבוצה 15)

This file has two parts. **Part 1** is the SAD course's shared architecture conventions, copied from `cloned/PATTERNS.md` without changes. **Part 2** is our own domain: what the system is, its entities, use cases, decisions and open points. Part 2 is deliberately short; the detail lives in `docs/` (see the document map at the end) and is read from there when needed.

The sample project in `cloned/` is for the conventions only. Do not copy its domain (workers, products, orders).

---

# Part 1: Architecture conventions (verbatim from `cloned/PATTERNS.md`)

# PATTERNS.md: Shared Architecture Conventions for SAD Student Projects

This file documents the conventions every SAD student project follows. **Inherit these patterns as-is in your own project's `CLAUDE.md` (by reference or by copy).** Your `CLAUDE.md` should describe your own domain (entities, use cases, decisions) and lean on this file for the architectural pieces that don't change between projects.

If you find yourself wanting to violate a rule here, raise it with the instructor first. These decisions are intentional for pedagogical reasons; the cost of deviating is paid by you and by anyone trying to read your code.

---

## The Human vs. AI Distinction: Course-Wide Principle

This distinction is central to how you should approach work in this course. Do not blur it.

**Humans must do this** (AI cannot substitute, even though AI will later use the output):
- Organizational context: who the business is, what problem it has, why it matters
- Stakeholder identification and needs elicitation
- Problem statement and project scope
- Initial domain modeling: what entities exist, what relationships make sense
- Deciding which use cases exist and which don't (e.g., deciding Login is an NFR, not a UC)
- Prioritization and tradeoffs

**AI can accelerate this** (once the human thinking is done):
- Structuring requirements into user story format
- Writing VP18-style UC specs from a brief description
- Generating the UC diagram HTML from the spec data
- Generating entity classes, stored procedures, and panels from UC specs + implementation notes
- Checking consistency between artifacts (traceability)

Project artifacts are produced in this order: organization/problem context → requirements → UC specs → code. Each is input to the next.

---

## Architecture: Key Patterns

### Entity Pattern
Every entity class is self-contained. Each one owns:
- Private fields + getters/setters
- Constructor with `bool is_new`: if `true`, calls `getNextXYZId()` to assign a new PK, then calls `createXYZ()`, and adds to `Program.list` only if it returned `true`; if `false`, just sets fields (used during loading)
- `createXYZ()`, `updateXYZ()`, `deleteXYZ()`: each builds a `SqlCommand` with a stored procedure. `SQL_CON.execute_non_query` shows the success or error message itself, so a panel adds no message of its own, and returns `true` on success; all three methods return that value. **The lists change only when the database did:** `deleteXYZ()` removes the object from `Program.XYZs` only on `true`, and a panel whose `updateXYZ()` returned `false` puts the previous values back (see `WorkerPanel`)
- `static initXYZs()`: loads all records from DB into `Program.XYZs`, always calls constructor with `is_new = false`
- `static seekXYZ(id)`: searches `Program.XYZs` by ID
- `static getNextXYZId()`: returns `max(id) + 1` over `Program.XYZs` (or `1` if the list is empty). See "Primary Key Strategy" below.

### Primary Key Strategy
**Primary keys are assigned in C#, not by the database.**

- DDL: every PK is `INT NOT NULL PRIMARY KEY`. Do **not** use `IDENTITY(1,1)`.
- The entity class's `static getNextXYZId()` returns `max(id) + 1` over the in-memory list.
- The `is_new` constructor calls `getNextXYZId()` before `createXYZ()` to assign the new row's PK.
- Create stored procedures take the PK as the first parameter (`@<entity>_id`). They do **not** use `SCOPE_IDENTITY()` and do **not** return the new ID.

This is deliberate: students can read the full lifecycle of an ID in one place (the C# constructor), and DB writes are deterministic from the entity's state. Concurrency is not a concern in the single-user teaching context.

### Enumerations: CHECK Constraint, Never a Lookup Table
An attribute with a fixed set of values (status, type, role, category) is an **enumeration**, not a related entity.

- **DB:** store it as text on the entity's own column (`NVARCHAR(20)`) with a `CHECK (<column> IN (N'…', N'…'))` constraint listing every legal value. **Do not create a lookup/reference table, and do not make it a foreign key.**
- **C#:** declare a matching `enum`. Where the values contain spaces, use underscores in the enum and a small `XyzHelper` with `ToDisplayString()` / `FromDisplayString()` to convert.
- **UI:** populate combo boxes from `Enum.GetValues(typeof(Xyz))`, never from a DB query.
- The `CHECK` list and the `enum` must stay identical; adding a value means editing both and re-running the schema script.

A separate table is for data users create and change. A fixed value list is already declared in code; a second copy in a table adds a join, a load step and a way for the two to drift apart. *(Sample project example: `Title` enum in `Title.cs` + `CK_WORKER_TITLE` on `Workers.workerTitle`.)*

### In-Memory Lists
All data lives in `Program.*` static lists after startup. No DB calls during normal use except writes.

`initLists()` load order is strict: **base entities first, then entities with FK references, then association classes last.** Each project's CLAUDE.md states its own concrete order.

### DB Operations
All DB access goes through stored procedures. **No ad-hoc SQL strings in application code.** This is an NFR.

### Business Logic Lives in C#
Every rule, validation, calculation, report aggregation and multi-entity action is a method on an entity class, with the source rule (`BR-n`) in a comment. Stored procedures only load and save rows: no conditions, no calculations, no `GROUP BY`, no updates of other tables. This is a requirement of Part C.

- **Panels hold no rules.** They call an entity method and show the Hebrew message it returns.
- **Check everything, then change.** An action method checks all its conditions before its first change.
- **Saving several rows together** goes through one method in `SQL_CON` that runs the CRUD commands inside a single `SqlTransaction`: all of them are saved, or none.
- **Actions started by time** (reminders, expiry, daily checks) run when the application starts, from `Program.runTimeActions()`. No timer, background service or scheduled task. Each is a `static int` method that handles everything due by now, never handles the same thing twice, and returns how many rows it handled. The use case diagram still shows «system» זמן as the actor.
- **A status changes only through an action method** (`cancel()`, `approve()`), never by editing the field.

### Panel Navigation
Single-window model. All screens are `UserControl` panels. Navigation: `mainForm.showPanel(new XYZPanel())`. Every panel has a Back button; `mainForm.showHome()` returns to the logged-in role's home. **No additional Forms or dialogs during normal operation.**

### Inheritance: Table-per-Subclass
When an entity has subtypes, use table-per-subclass: a base table for the parent + one table per subclass holding only the subclass's unique fields + a FK to the base table. Load with a LEFT JOIN and check for `DBNull.Value` to determine subtype. *(Sample project example: `Order` base with `DeliveryOrder` / `PickupOrder` subclasses.)*

### Association Class
When a many-to-many relationship has its own attributes, model it as an association class linking the two sides. In the C# class, both sides are stored as **object references, not IDs**. *(Sample project example: `OrderItem` linking `Order` ↔ `Product` with quantity and unit price.)*

### No Service Layer
Entity classes own their own DB methods. One file per entity. This is intentional for teaching: students see the full lifecycle of an entity in one place.

---

## UC Diagram: Conventions

The diagram is generated from inline JavaScript data and rendered by an external shared script. Rules:

- All data globals must use `var` (not `const`/`let`) so they become `window` properties
- Wireframes are embedded as `useCaseDocs[id].wireframe` HTML strings, **not** as separate files
- All wireframe visible text must be in Hebrew; all form fields use `disabled`; no `<script>` tags inside wireframes
- The `[hidden] { display: none !important; }` style override is required in `<head>` for tab switching to work
- **Login/authentication must never appear as a UC.** Note it only in the `assumptions` array.

### Two-Layer UC Spec Format
Each detailed UC has two sections:
1. **Formal spec** (analysis level): behavioral, technology-neutral. No class names, SP names, or field names.
2. **Implementation Notes** (design level, clearly labelled): maps behavioral steps to specific classes, methods, and stored procedures.

This separation is intentional and pedagogically important. Do not merge them.

---

## Language Conventions

| Context | Language |
|---|---|
| C# code (classes, methods, variables) | English |
| UI labels, button text, MessageBox text | Hebrew |
| DB text fields | Hebrew (use `NVARCHAR`, never `VARCHAR`) |
| Student guide docs (`docs/*.md`) | Hebrew |
| Analysis documents (requirements, data dictionary, business rules, UC specs) | The language the team wrote them in, usually Hebrew with English names. Never translate them. (In this sample: English) |
| UC diagram text (actor labels, UC names, flow steps) | Hebrew |

### RTL Layout for Hebrew UI

RTL and the visual design come from one place, `Theme.cs`. `mainForm.showPanel` calls `Theme.Apply` on every screen, so a panel never sets `RightToLeft`, colors or fonts itself.

- **Root form:** `RightToLeft = Yes` and `RightToLeftLayout = true` (title bar). `RightToLeftLayout` does not reach the panels inside the form; `Theme` handles them.
- **Layout with panels, not positions.** Use `TableLayoutPanel`, `FlowLayoutPanel` and `Dock`. The first two mirror themselves in RTL; controls with a fixed `Location` do not, and break on laptops with 125% or 150% scaling. `Dock` does not mirror: `Dock = Right` is the right side of the screen.
- **Alignment is mirrored too.** Under RTL, `MiddleLeft` means the Hebrew starting side, the right.
- **Fields typed left to right** (phone, email, link, password): `Tag = "ltr"` on the text box.
- **Messages only through** `Theme.Info`, `Theme.Error` and `Theme.Confirm`. A plain `MessageBox.Show` displays Hebrew left to right.
- **Phone, email or code inside a Hebrew sentence:** wrap it with `Theme.Ltr(...)` so it does not flip. Tables do this by themselves.
- **Dates** are `dd/MM/yyyy`, set once by `Theme.InitHebrew()` in `Main`.
- **Database:** every column that can hold Hebrew is `NVARCHAR`, including addresses and free text, and Hebrew values in SQL are written `N'...'`. Otherwise the text is saved as `?????`.

### Visual Design
- The choices (palette, font, menu, buttons, tables, density) are the `DESIGN CHOICES` block at the top of `Theme.cs`, produced by `design/design-picker.html`. To change the design, choose again and replace that block only.
- Panels say what a control **is** with `Tag`, and `Theme` decides how it looks: `title`, `subtitle`, `muted`, `card`, `brand`, `primary`, `danger`, `ltr`.
- Each role's home panel defines one list of `MenuEntry`; the tiles and the menu are both built from it.
- Every use case in scope has a screen, or a button on one (`docs/design/screen-map.md`): manage, view (read-only), action, or report.
- `WorkerPanel` is the model for every screen that manages or views data. What must be copied from it:
  - **Back** always calls `mainForm.showHome()`, never a fixed home panel, because the same screen can serve several roles.
  - `SelectionChanged` loads a row only when `grid.Focused`. The table selects a row by itself while it loads, and without this check Delete could remove a row that nobody chose.
  - Every row keeps its object in `Tag`.
- **The logged-in user is passed along:** `LoginPanel` gives the user object to the constructor of the home panel (`new CRUDPanel(emp)`), and the home panel gives it to every screen that shows only that user's data (`new WatchOrdersPanel(emp)`).
- **Who sees what:** an actor who handles only their own data, such as a customer, sees, edits and cancels only their own rows. If the same entity also has a staff screen, the panel gets the user as a parameter, and `null` means all the rows.
- **Fields by type:** linked entity: a combo box that shows names. Fixed values: a combo box with Hebrew labels. Date: `DateTimePicker` (with `ShowCheckBox` if it may be empty). Number: `NumericUpDown`. Yes/no: `CheckBox`. An ID that the system assigns is not shown as a field.
- **Values stored in English** (status codes, true/false) are shown in Hebrew, in tables and in lists, as `TitleHelper` does.
- **Tables:** show names, not internal numbers. `Theme` sets the column widths by content; with more than 6 columns, leave the less important ones to the details card.
- `dotnet run --project <project> -- --screens docs/design/screens` saves a picture of every screen, to check how they look.
- `dotnet run --project <project> -- --test docs/design/tests` uses the screens like a real user (`ScreenTests.cs`): logs in as each role, fills fields, clicks buttons, and checks the screen and the database. Every test runs in a transaction that is cancelled at the end, so the data does not change. All database access must go through `SQL_CON`, otherwise it escapes that transaction.

---

## Git

The repository is the group's shared state; the database is not. Anything a teammate
needs in order to reproduce the project must be committed.

- **Commit at the phase boundaries** listed in `LESSON_STEPS`. `git pull` before starting
  work, push when the phase is done.
- **Never commit credentials or build output:** `.mcp.json`, `app.config`, `cloned/`,
  `bin/`, `obj/`. The `.gitignore` already covers these; do not override it. If
  credentials are pushed by mistake, rotate the password: deleting the file does not
  remove it from history.
- **Schema changes go into `scripts/*.sql` and get committed.** Never apply a change by
  hand to the database alone: the database is a derived artifact, and a teammate who
  pulls and re-runs the scripts would silently lose the change.
- **Claude runs the git commands.** Students should not run git in the terminal: it is
  often not on the terminal's PATH on student machines, which produces a confusing
  "command not found".

---

## Decisions Already Made: Do Not Revisit Without Discussion

These apply across all SAD projects:

- **Login is not a UC.** Authentication is an NFR precondition. A `LoginPanel` is a technical artifact. Do not add Login to UC diagrams or UC specs.
- **Wireframes belong inside the UC diagram modal**, not in separate files.
- **No ad-hoc SQL.** All DB operations use stored procedures.
- **No service layer.** Entity classes own their own DB methods and the business logic.
- **No business logic in SQL.** Stored procedures are CRUD only; rules and calculations are C# methods.
- **Single window, panel navigation.** No additional forms or dialogs during normal operation.


---

# Part 2: Our project

Our documents are in Hebrew with English names (UC-n, FR-n, BR-n, class names). They stay that way; never translate them. Code and database names are English, UI text is Hebrew (see "Language Conventions" above).

## What the system is

A Windows Desktop control-and-analysis system for the nursery "בתי צמיחה מי עמי" (≈50 employees, ≈20 greenhouses, B2B seedlings). It runs **beside** Priority (the ERP) and does not replace it. Every day the planning controller (אחראית תפ"י) imports the production-reports table exported from Priority as an Excel/CSV file; the system keeps every import in a history database, checks each report against the expected quantity for its stage and against configurable thresholds, and shows only the exceptions. Managers get trend dashboards built from the history. **Corrections stay in Priority**: the system never writes to Priority and never holds corrected numbers of its own; a corrected row comes back in the next import and is rechecked (BR-2).

**Problems it solves** (org-analysis/03-problems.md, P-numbers): the daily check is done by eye, report by report, about 42 hours a week, with no rules or alerts (P7); no threshold for what counts as a deviation (P11·P15); reports are not validated when entered (P2·P3·P8); scrap does not update the quantity of later stages (P1, P18); wrong corrections go unnoticed (P17); and nothing is kept, so there is no work-order history, no measure of data reliability, no time-to-fix and no trends (P9, P10, P16, P19–P21).

**Objectives**: replace the by-eye check with threshold-based exception detection; keep full history with versions; track every exception until it is fixed or marked negligible; give managers trends by worker, operation, stage and crop. **Out of scope by the organization's own decision** (not by us): royalties (T1–T10, R1, R2, R3, R5), work orders that were never reported (P4), greenhouse locations (P5·P6), the handheld terminal UI (P12), and field follow-up of exceptions. When two readings of a requirement are possible, prefer the one that keeps the system an import-check-view tool that never edits report numbers.

## Actors

| Actor (as in 00e-use-cases.md) | Role value / flag in code | Does |
|---|---|---|
| אחראי תפ"י | `UserRole.PlanningController` | imports, runs checks, handles exceptions, sets thresholds, names devices |
| מנהל תפעול וייצור | `UserRole.OperationsManager` | worker and work-order files, open exceptions by age, trend reports |
| מנכ"ל | `UserRole.CEO` | worker file, trend reports, export of the crop report |
| מנהל מערכת | `User.isSystemAdmin = true` (a flag, not a role; today the operations manager) | manages users and permissions |

Not actors: time, Priority, field managers, agronomists, production workers. **Login is not a use case** (NFR-1, a precondition); there is a `LoginPanel` and a home panel per role.

## Entities (dictionary name ↔ English class) and load order

The English names are used in code, the database and the `Program.*` lists. Dictionary section numbers are 3.1.x in `docs/00a-data-dictionary.md`.

| Dictionary | Class | Owner of the data | Notes |
|---|---|---|---|
| משתמש (3.1.11) | `User` | system | CRUD (FR-15) |
| סוג צמח (3.1.6) | `PlantType` | Priority | created at import (FR-1.2); a class, not an enum |
| עובד (3.1.7) | `Worker` | Priority + local name | key is the device id; name is added by FR-11 |
| ייבוא קובץ (3.1.1) | `ImportFile` | system | append-only |
| סף חריגה (3.1.8) | `Threshold` | system | CRUD (FR-14) |
| פק"ע (3.1.2) | `WorkOrder` | Priority | created at import; read-only; `status` is stored (FR-2.8, BR-8) |
| דיווח ייצור (3.1.3) | `ProductionReport` | Priority | changes only through import (BR-2) |
| גרסת דיווח (3.1.4) | `ReportVersion` | system | composition under `ProductionReport`; append-only |
| הרצת בדיקה (3.1.9) | `CheckRun` | system | append-only |
| חריגה (3.1.10) | `ExceptionRecord` | system | **the diagram's `Exception` is renamed `ExceptionRecord` in code and DB** (it would collide with `System.Exception`); the design documents keep "Exception" |
| שלב ייצור (3.1.5) | `ProductionStage` (enum) | fixed list | Cutting, Transfer, Planting, Spacing, ReadyForSale; the enum order is the stage order |

Other enums (CHECK constraint + C# enum, per the pattern above): `WorkOrderStatus`, `ImportStatus`, `ExceptionStatus`, `CheckType`, `ActiveStatus`, `UserRole`. Their values are in `docs/design/class-diagram.md` §2; the Hebrew display strings come from the dictionary.

**Load order** (`initLists()`): `Users → PlantTypes → Workers → ImportFiles → Thresholds → WorkOrders → ProductionReports → ReportVersions → CheckRuns → ExceptionRecords`. There is no inheritance and no association class in this model.

**Keys.** Every table has an `INT` primary key assigned in C#, as in Primary Key Strategy above. The natural identifiers from Priority and the users are `UNIQUE` NVARCHAR columns and are what the import matches on: `WorkOrder.workOrderNumber`, `ProductionReport.reportId`, `Worker.deviceId`, `PlantType.name`, `User.username`, `User.email`. Foreign keys always use the INT id.

**Computed members** (a leading `/` in the class diagram) are C# properties or methods, not columns. Exception: `WorkOrder.status` is stored.

## Use cases in scope

The scope is the whole system: all 16 use cases, covering FR-1 to FR-15. No requirement is marked Won't, so nothing is excluded. Behavior is defined in `docs/00e-use-cases.md` and the acceptance criteria in `docs/00c-user-stories.md`.

| UC | Name | Actor | FR |
|---|---|---|---|
| UC-1 | ייבוא קובץ דיווחי ייצור | אחראי תפ"י | FR-1 |
| UC-2 | הרצת בדיקה | אחראי תפ"י | FR-2 |
| UC-3 | צפייה בחריגות וסינון | אחראי תפ"י | FR-3 |
| UC-4 | סימון חריגה כזניחה (extend of UC-3) | אחראי תפ"י | FR-5 |
| UC-5 | צפייה בכמות הצפויה של פק"ע | אחראי תפ"י | FR-6 |
| UC-6 | צפייה בתיק פק"ע | אחראי תפ"י, מנהל תפעול וייצור | FR-7 |
| UC-7 | צפייה בדיווחים מתוקנים | אחראי תפ"י | FR-8 |
| UC-8 | צפייה בתיק עובד | מנהל תפעול וייצור, מנכ"ל | FR-9 |
| UC-9 | צפייה בחריגות פתוחות לפי ותק | אחראי תפ"י, מנהל תפעול וייצור | FR-10 |
| UC-10 | שיוך שם עובד למכשיר | אחראי תפ"י | FR-11 |
| UC-11 | הפקת דוח מגמות לפי גידול | מנהל תפעול וייצור, מנכ"ל | FR-12 |
| UC-12 | הפקת דוח מגמות לפי פעולה ושלב | מנהל תפעול וייצור, מנכ"ל | FR-13 |
| UC-13 | ניהול ספי חריגה (CRUD) | אחראי תפ"י | FR-14 |
| UC-14 | ניהול משתמשים (CRUD) | מנהל מערכת | FR-15 |
| UC-15 | חישוב הכמות הצפויה (include of UC-2 and UC-5; no actor, no screen) | (none) | FR-2, FR-6 |
| UC-16 | שינוי סף זמני (extend of UC-3) | אחראי תפ"י | FR-4 |

## Use cases started by time

A course decision, not up for discussion: an action that is due by time (reminder, expiry, daily check) runs **when the application starts**, from `Program.runTimeActions()`, and handles everything that became due since the last start. No timer, background service or scheduled task. Each action is a `static int` method that never handles the same item twice and returns how many rows it handled; the use case diagram shows «system» זמן as the actor. Our current use cases have no time actor (00e §5.1: every import and check is started by a user), so `runTimeActions()` is empty today and stays so unless a use case with that actor is added. The use cases and diagrams are not changed for this.

## Decisions already made

- **Login is an NFR** (NFR-1, NFR-2, NFR-5), not a use case. Permissions follow BR-9: only the system admin manages users; only the planning controller sets thresholds and marks exceptions negligible.
- **File interface only** (NFR-10): no connection to Priority, input is Excel or CSV, the system never writes back, and report fields cannot be edited in our system (BR-2, FR-1.6).
- **Business rules** live in entity methods with the `BR-n` in a comment; stored procedures stay CRUD-only. The calculation of BR-3 is written once (UC-15) and called from the check run and from the expected-quantity screen.
- **Naming and keys**: `ExceptionRecord` for the diagram's `Exception`; INT primary keys plus UNIQUE natural identifiers (see above).
- **No deletion of history** (NFR-3): no screen or method deletes a report, report version or exception, and nothing purges old records, at startup or otherwise. The two-year retention is only the minimum we keep. Hard delete exists only where the requirements allow it: a threshold that created no exception (FR-14.4.1) and a user that was created by mistake and performed no action (FR-15.4.1); both are Could.
- **Roles**: `UserRole` has the three business roles; "system admin" is a separate boolean, because the same person can hold both (BR-9, FR-15.3.1).
- **State diagrams do not exist yet.** They will be added as `docs/design/state-diagram-<EntityName>.md`. Until then do not invent states or transitions; implement only the status changes that the business rules and use case specs already state (BR-6, BR-7, BR-8), and put each behind an action method.
- **Every change against the original Part B PDF** is logged in `docs/changesFromPartBToPartC.md`. Update it whenever a document in `docs/` is changed in content.
- The "Implementation Notes" layer of the UC specs is still `TODO`; it is filled in during design, not guessed.

## Database

The project database is `mey_ami_mashtela` on Azure SQL (`Sad-group15-sql.database.windows.net`). The `mssql` MCP connects directly to it, so no `USE` statement is needed at the start of a batch. Azure SQL does not support `USE`; do not add it to queries or to `scripts/*.sql`. If a first connection fails with error 40613 ("database not currently available"), the database was paused: retry once. Credentials are never written here (see "Git").

**Stored procedures** (`scripts/stored_procedures.sql`, 38 procedures, executed on the database): `sp_<entity>_create / _update / _delete / _get_all / _get_by_id`, parameters named like the columns, CRUD only. By NFR-3 an entity has only the procedures it needs: `create`, `get_all` and `get_by_id` for every table; `update` only for `Users`, `Thresholds`, `Workers`, `WorkOrders`, `ProductionReports`, `ExceptionRecords`; `delete` only for `Users` (FR-15.4.1) and `Thresholds` (FR-14.4.1). The entity classes expose no `updateXYZ()` or `deleteXYZ()` where there is no procedure. `CREATE PROCEDURE` must be the first statement of a batch, so the file is run one procedure per batch (`GO` is not T-SQL).

**Team of four on one shared database:** every schema change goes into `scripts/*.sql` in the same commit, and one person runs it and tells the others. IDs are `max + 1` in memory, so two people adding rows at once get a duplicate key: use `--test` (rolled back) for experiments, and load demo data once with `--seed`.

## Settled: dictionary vs. class diagram (decided 2026-12-15, logged in `docs/changesFromPartBToPartC.md`)

The nine gaps of `docs/design/class-diagram.md` §7 are decided; `scripts/create_database.sql` implements them. Columns are `snake_case`, tables plural PascalCase, PKs `<entity>_id`.

- **Stored:** `ImportFile.reports_from/reports_to` (gap 2, nullable for a failed import); `ExceptionRecord.check_type` with `UNIQUE(production_report_id, check_type)` in every status (gap 9, FR-2.6); `ReportVersion.defect_reason` (added, BR-1); `ReportVersion` `UNIQUE(production_report_id, version_number)` (gap 4); `CheckRun.from_date/to_date` = the `reportDate` range actually checked (gap 7).
- **Derived in C#, no column:** new rows count (1), current version (3), stage serial (5), new/fixed exception counts (6), `ExceptionRecord`'s work order (8, via the report), `handlingTime`.
- **`closed_at`:** for a fixed exception, the `importedAt` of the import that brought the corrected row; for a negligible one, the time of marking.
- **Passwords:** column `password_hash`, PBKDF2-SHA256, per-user salt, at least 100,000 iterations, one string `iterations.salt.hash`. The first users are created by a `--seed` command-line switch through the `User` entity, never by the SQL script.
- **Thresholds:** updated in place, no history; the temporary threshold (FR-4) is in memory only. One active threshold per `(check_type, plant_type_id, stage)` by a filtered unique index.
- **WorkOrder** is created once and never updated by later imports (open question for the team).
- **DB checks** are only enums, `NOT NULL`, FK, UNIQUE, `>= 0`, `from <= to`; conditional rules (negligible reason, threshold value by type) stay in C#.

## Open

Still open: the lengths of Priority-sourced text columns (plant type name, strain, location, defect reason; marked `TODO` in the script); the password policy beyond the 8-character minimum; and the open questions of `docs/00-requirements.md` §4.

## (Former list, kept for reference) dictionary vs. class diagram gaps

1. `ImportFile`: the dictionary has four row counters (new, corrected, identical, rejected); the diagram has three (new is derived).
2. `ImportFile`: dictionary "טווח תאריכי הדיווחים" is one computed field; the diagram has `/reportsFrom` and `/reportsTo`.
3. `ProductionReport`: the dictionary has "גרסה נוכחית" (≥ 1, stored, required); the diagram does not.
4. `ReportVersion`: the dictionary says `versionNumber` is unique within its report; the diagram has only `{>= 1}`.
5. `ProductionStage`: the dictionary has a serial number 1–5; the diagram uses the enum order.
6. `CheckRun`: the dictionary has "חריגות חדשות" and "חריגות שתוקנו" counters; the diagram has only `checkedReportsCount`.
7. `CheckRun`: dictionary "טווח הבדיקה" is one field; the diagram has `fromDate` and `toDate`.
8. `ExceptionRecord`: the dictionary has a direct reference to the work order; the diagram reaches it only through `ProductionReport`.
9. `ExceptionRecord`: the dictionary has "סוג בדיקה" (needed for "one exception per report and check type", FR-2.6); the diagram has no such attribute, only `Threshold.checkType`. This one affects the schema and the uniqueness check, so settle it before the DDL.

Also open: the password hash algorithm is not chosen (NFR-5 says only "one-way hash"); and the open questions of `docs/00-requirements.md` §4 (initial thresholds, stability of the Priority export format, initial minimum duration).

## Document map

| Read | For |
|---|---|
| `docs/00-requirements.md` | the proposed system, scope, FR-n (with SMART sub-requirements), NFR-n, open questions |
| `docs/00a-data-dictionary.md` | **field formats, required, unique, ranges, who owns the data** (3.1.x) |
| `docs/00b-business-rules.md` | **every rule the code enforces**, by `BR-n` |
| `docs/00e-use-cases.md` | actors, the 16 use cases, flows, screens (5.4), requirement-to-UC matrix; **what counts as correct behavior** |
| `docs/00c-user-stories.md` | US-1 to US-29 with **acceptance criteria** and priorities; story-to-requirement traceability |
| `docs/design/class-diagram.md` | classes, attributes, enums, the 17 relationships, assumptions, dictionary-vs-diagram gaps |
| `docs/org-analysis/` | `01-organization` (who they are), `02-interviews` (sources S1–S6), `03-problems` (P/R table and problem statement), `04-business-processes` (processes and BPMN) |
| `docs/changesFromPartBToPartC.md` | log of every change against the Part B PDF |
| `docs/PartB_Group15.pdf`, `docs/_extracted/` | the original; consult only where the markdown is unclear |
| `cloned/` | the course's sample project; conventions only (`cloned/PATTERNS.md`), never its domain |

Do not copy the dictionary, the rules or the use case specs into this file: it is loaded in every session and must not grow with them.
