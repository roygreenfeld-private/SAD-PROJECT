-- =====================================================================
-- create_database.sql : סכמת מסד הנתונים של מערכת בקרת דיווחי ייצור (קבוצה 15)
-- =====================================================================
-- מסד הנתונים: mey_ami_mashtela על Azure SQL (Sad-group15-sql.database.windows.net).
--   * אין CREATE DATABASE ואין USE: ה-MCP מתחבר ישירות למסד, ו-Azure SQL אינו תומך ב-USE.
--   * הסקריפט נועד למסד ריק. הוא אינו מוחק טבלאות קיימות.
--
-- מוסכמות (CLAUDE.md, Part 1):
--   * מפתח ראשי: INT NOT NULL, בלי IDENTITY. המפתח מוקצה ב-C# (getNextXYZId), ושמו <entity>_id.
--   * ערך סופי (enum): NVARCHAR(20) עם CHECK. אין טבלאות עזר. ה-CHECK וה-enum ב-C# חייבים להיות זהים.
--     ערכי ה-enum נשמרים באנגלית; התצוגה בעברית נעשית ב-C#.
--   * שמות: טבלאות ברבים ב-PascalCase, עמודות ב-snake_case, אילוצים PK_/FK_/UQ_/CK_/IX_.
--   * מפתחות זרים: ON DELETE NO ACTION ON UPDATE NO ACTION. אין מחיקה מדורגת.
--   * ה-DB מכיל רק אילוצי שלמות (enum, NOT NULL, FK, UNIQUE, >= 0, from <= to).
--     תנאים מותנים (למשל negligible_reason חובה בסטטוס Negligible) נאכפים ב-C#.
--   * שדות מחושבים (/ בתרשים המחלקות) אינם עמודות, חוץ מהחריג המתועד ב-ImportFiles.
--   * הסדר הוא סדר הטעינה ב-initLists():
--     Users, PlantTypes, Workers, ImportFiles, Thresholds, WorkOrders,
--     ProductionReports, ReportVersions, CheckRuns, ExceptionRecords.
--
-- החלטות שאושרו וסוטות מהתרשים (מתועדות ב-docs/changesFromPartBToPartC.md):
--   1. ImportFiles.reports_from / reports_to נשמרות כעמודות (בתרשים: מחושבות).
--   2. ExceptionRecords.check_type נוספה (בתרשים אין; המילון והכלל FR-2.6 דורשים).
--   3. ReportVersions.defect_reason נוספה (BR-1: הערך הקודם נשמר).
--   4. Users.password_hash במקום password (NFR-5: גיבוב חד-כיווני, PBKDF2).
--   5. UNIQUE(production_report_id, version_number) ב-ReportVersions (המילון).
-- =====================================================================


-- ---------------------------------------------------------------------
-- Users : משתמש (3.1.11)
-- ---------------------------------------------------------------------
CREATE TABLE Users (
    user_id          INT           NOT NULL,
    full_name        NVARCHAR(50)  NOT NULL,
    username         NVARCHAR(50)  NOT NULL,
    password_hash    NVARCHAR(200) NOT NULL,   -- PBKDF2-SHA256: iterations.salt.hash (NFR-5)
    role             NVARCHAR(20)  NOT NULL,   -- UserRole
    is_system_admin  BIT           NOT NULL,   -- BR-9: דגל נפרד מהתפקיד
    email            NVARCHAR(100) NOT NULL,
    status           NVARCHAR(20)  NOT NULL,   -- ActiveStatus
    CONSTRAINT PK_USER          PRIMARY KEY (user_id),
    CONSTRAINT UQ_USER_USERNAME UNIQUE (username),
    CONSTRAINT UQ_USER_EMAIL    UNIQUE (email),
    CONSTRAINT CK_USER_ROLE     CHECK (role IN (N'CEO', N'OperationsManager', N'PlanningController')),
    CONSTRAINT CK_USER_STATUS   CHECK (status IN (N'Active', N'Inactive'))
);
GO


-- ---------------------------------------------------------------------
-- PlantTypes : סוג צמח (3.1.6). נוצר בייבוא (FR-1.2)
-- ---------------------------------------------------------------------
CREATE TABLE PlantTypes (
    plant_type_id  INT          NOT NULL,
    name           NVARCHAR(50) NOT NULL,      -- TODO: האם 50 תווים מספיקים לשמות סוגי צמח ב-Priority? (מבנה הקובץ טרם נראה)
    CONSTRAINT PK_PLANT_TYPE      PRIMARY KEY (plant_type_id),
    CONSTRAINT UQ_PLANT_TYPE_NAME UNIQUE (name)
);
GO


-- ---------------------------------------------------------------------
-- Workers : עובד (3.1.7). המפתח הטבעי הוא מזהה המכשיר; השם מתווסף ב-FR-11
-- ---------------------------------------------------------------------
CREATE TABLE Workers (
    worker_id    INT          NOT NULL,
    device_id    NVARCHAR(50) NOT NULL,
    worker_name  NVARCHAR(50) NULL,
    CONSTRAINT PK_WORKER           PRIMARY KEY (worker_id),
    CONSTRAINT UQ_WORKER_DEVICE_ID UNIQUE (device_id)
);
GO


-- ---------------------------------------------------------------------
-- ImportFiles : ייבוא קובץ (3.1.1). הוספה בלבד
-- ---------------------------------------------------------------------
CREATE TABLE ImportFiles (
    import_file_id        INT           NOT NULL,
    file_name             NVARCHAR(200) NOT NULL,
    imported_at           DATETIME2     NOT NULL,
    imported_by_user_id   INT           NOT NULL,   -- importedBy (קשר 9)
    -- סטייה מאושרת מהתרשים: נשמרים ולא מחושבים. שורה זהה או נדחית לא יוצרת אובייקט,
    -- ולכן אי אפשר לשחזר את הטווח של הקובץ מהקשרים. NULL בייבוא שנכשל (אין שורות שנקלטו).
    reports_from          DATE          NULL,
    reports_to            DATE          NULL,
    corrected_rows_count  INT           NOT NULL,
    identical_rows_count  INT           NOT NULL,
    rejected_rows_count   INT           NOT NULL,
    -- "שורות חדשות" אינו עמודה: נגזר ב-C# ממספר הדיווחים שה-first_import שלהם הוא הייבוא הזה.
    error_details         NVARCHAR(MAX) NULL,       -- טקסט אחד לכל ייבוא: מספר שורה וסיבת דחייה (FR-1.5)
    status                NVARCHAR(20)  NOT NULL,   -- ImportStatus
    CONSTRAINT PK_IMPORT_FILE      PRIMARY KEY (import_file_id),
    CONSTRAINT FK_IMPORT_FILE_USER FOREIGN KEY (imported_by_user_id) REFERENCES Users(user_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_IMPORT_FILE_CORRECTED CHECK (corrected_rows_count >= 0),
    CONSTRAINT CK_IMPORT_FILE_IDENTICAL CHECK (identical_rows_count >= 0),
    CONSTRAINT CK_IMPORT_FILE_REJECTED  CHECK (rejected_rows_count >= 0),
    CONSTRAINT CK_IMPORT_FILE_RANGE     CHECK (reports_from IS NULL OR reports_to IS NULL OR reports_from <= reports_to),
    CONSTRAINT CK_IMPORT_FILE_STATUS    CHECK (status IN (N'Completed', N'Failed'))
);
GO


-- ---------------------------------------------------------------------
-- Thresholds : סף חריגה (3.1.8). CRUD מלא של אחראית התפ"י (FR-14)
-- ---------------------------------------------------------------------
CREATE TABLE Thresholds (
    threshold_id         INT           NOT NULL,
    check_type           NVARCHAR(20)  NOT NULL,   -- CheckType
    plant_type_id        INT           NULL,       -- NULL = כל סוגי הצמח (קשר 16)
    stage                NVARCHAR(20)  NULL,       -- ProductionStage; NULL = כל השלבים
    threshold_value      DECIMAL(10,2) NULL,       -- חובה לכל סוג בדיקה חוץ מ-StageSkip: נאכף ב-C# (FR-14.1.2)
    effective_from       DATETIME2     NOT NULL,   -- BR-5
    note                 NVARCHAR(MAX) NULL,
    updated_by_user_id   INT           NOT NULL,   -- updatedBy (קשר 17)
    status               NVARCHAR(20)  NOT NULL,   -- ActiveStatus
    CONSTRAINT PK_THRESHOLD            PRIMARY KEY (threshold_id),
    CONSTRAINT FK_THRESHOLD_PLANT_TYPE FOREIGN KEY (plant_type_id) REFERENCES PlantTypes(plant_type_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_THRESHOLD_USER       FOREIGN KEY (updated_by_user_id) REFERENCES Users(user_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_THRESHOLD_CHECK_TYPE CHECK (check_type IN (N'QuantityGap', N'StageSkip', N'MaxDuration', N'MinDuration')),
    CONSTRAINT CK_THRESHOLD_STAGE      CHECK (stage IS NULL OR stage IN (N'Cutting', N'Transfer', N'Planting', N'Spacing', N'ReadyForSale')),
    CONSTRAINT CK_THRESHOLD_VALUE      CHECK (threshold_value IS NULL OR threshold_value >= 0),
    CONSTRAINT CK_THRESHOLD_STATUS     CHECK (status IN (N'Active', N'Inactive'))
);
GO

-- "סף פעיל אחד לכל צירוף של סוג בדיקה, סוג צמח ושלב" (המילון). ב-SQL Server NULL שווה ל-NULL באינדקס ייחודי,
-- ולכן "כל סוגי הצמח" ו"כל השלבים" נאכפים נכון.
CREATE UNIQUE INDEX IX_THRESHOLD_ONE_ACTIVE
    ON Thresholds (check_type, plant_type_id, stage)
    WHERE status = N'Active';
GO


-- ---------------------------------------------------------------------
-- WorkOrders : פק"ע (3.1.2). נוצרת בייבוא, קריאה בלבד; status נשמר (FR-2.8, BR-8)
-- ---------------------------------------------------------------------
CREATE TABLE WorkOrders (
    work_order_id      INT          NOT NULL,
    work_order_number  NVARCHAR(50) NOT NULL,
    plant_type_id      INT          NOT NULL,      -- קשר 1
    strain_name        NVARCHAR(50) NOT NULL,      -- TODO: האם 50 תווים מספיקים לשם זן מ-Priority?
    planned_quantity   INT          NOT NULL,
    location           NVARCHAR(50) NULL,          -- TODO: האם 50 תווים מספיקים למיקום מ-Priority?
    status             NVARCHAR(20) NOT NULL,      -- WorkOrderStatus
    CONSTRAINT PK_WORK_ORDER        PRIMARY KEY (work_order_id),
    CONSTRAINT UQ_WORK_ORDER_NUMBER UNIQUE (work_order_number),
    CONSTRAINT FK_WORK_ORDER_PLANT_TYPE FOREIGN KEY (plant_type_id) REFERENCES PlantTypes(plant_type_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_WORK_ORDER_QUANTITY CHECK (planned_quantity > 0),
    CONSTRAINT CK_WORK_ORDER_STATUS   CHECK (status IN (N'Open', N'Closed'))
);
GO


-- ---------------------------------------------------------------------
-- ProductionReports : דיווח ייצור (3.1.3). משתנה רק בייבוא (BR-2)
-- ---------------------------------------------------------------------
CREATE TABLE ProductionReports (
    production_report_id    INT          NOT NULL,
    report_id               NVARCHAR(50) NOT NULL,   -- המזהה הקבוע מ-Priority
    work_order_id           INT          NOT NULL,   -- קשר 2
    worker_id               INT          NOT NULL,   -- קשר 6
    stage                   NVARCHAR(20) NOT NULL,   -- ProductionStage
    report_date             DATE         NOT NULL,
    start_time              TIME(0)      NULL,
    end_time                TIME(0)      NULL,
    good_quantity           INT          NOT NULL,
    defect_quantity         INT          NOT NULL,
    defect_reason           NVARCHAR(200) NULL,      -- TODO: האם 200 תווים מספיקים לסיבת פסילה מ-Priority?
    first_import_file_id    INT          NOT NULL,   -- firstImport (קשר 3)
    last_import_file_id     INT          NOT NULL,   -- lastImport (קשר 4)
    -- "גרסה נוכחית" אינה עמודה: נגזרת ב-C# (1 ועוד מספר ה-ReportVersions של הדיווח).
    CONSTRAINT PK_PRODUCTION_REPORT          PRIMARY KEY (production_report_id),
    CONSTRAINT UQ_PRODUCTION_REPORT_ID       UNIQUE (report_id),
    CONSTRAINT FK_PRODUCTION_REPORT_ORDER    FOREIGN KEY (work_order_id)        REFERENCES WorkOrders(work_order_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_PRODUCTION_REPORT_WORKER   FOREIGN KEY (worker_id)            REFERENCES Workers(worker_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_PRODUCTION_REPORT_FIRST    FOREIGN KEY (first_import_file_id) REFERENCES ImportFiles(import_file_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_PRODUCTION_REPORT_LAST     FOREIGN KEY (last_import_file_id)  REFERENCES ImportFiles(import_file_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_PRODUCTION_REPORT_STAGE    CHECK (stage IN (N'Cutting', N'Transfer', N'Planting', N'Spacing', N'ReadyForSale')),
    CONSTRAINT CK_PRODUCTION_REPORT_GOOD     CHECK (good_quantity >= 0),
    CONSTRAINT CK_PRODUCTION_REPORT_DEFECT   CHECK (defect_quantity >= 0)
);
GO


-- ---------------------------------------------------------------------
-- ReportVersions : גרסת דיווח (3.1.4). הרכבה תחת ProductionReports; הוספה בלבד (NFR-3)
-- מחזיקה את הערכים הקודמים כפי שהיו (BR-1)
-- ---------------------------------------------------------------------
CREATE TABLE ReportVersions (
    report_version_id     INT           NOT NULL,
    production_report_id  INT           NOT NULL,   -- קשר 5 (הרכבה)
    version_number        INT           NOT NULL,
    import_file_id        INT           NOT NULL,   -- קשר 7: הייבוא שהביא את הגרסה
    worker_id             INT           NOT NULL,   -- קשר 8
    stage                 NVARCHAR(20)  NOT NULL,
    report_date           DATE          NOT NULL,
    start_time            TIME(0)       NULL,
    end_time              TIME(0)       NULL,
    good_quantity         INT           NOT NULL,
    defect_quantity       INT           NOT NULL,
    defect_reason         NVARCHAR(200) NULL,       -- תוספת מאושרת: שינוי בסיבה בלבד הוא תיקון, והערך הקודם נשמר (BR-1)
    CONSTRAINT PK_REPORT_VERSION         PRIMARY KEY (report_version_id),
    CONSTRAINT UQ_REPORT_VERSION_NUMBER  UNIQUE (production_report_id, version_number),
    CONSTRAINT FK_REPORT_VERSION_REPORT  FOREIGN KEY (production_report_id) REFERENCES ProductionReports(production_report_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_REPORT_VERSION_IMPORT  FOREIGN KEY (import_file_id) REFERENCES ImportFiles(import_file_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_REPORT_VERSION_WORKER  FOREIGN KEY (worker_id) REFERENCES Workers(worker_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_REPORT_VERSION_NUMBER  CHECK (version_number >= 1),
    CONSTRAINT CK_REPORT_VERSION_STAGE   CHECK (stage IN (N'Cutting', N'Transfer', N'Planting', N'Spacing', N'ReadyForSale')),
    CONSTRAINT CK_REPORT_VERSION_GOOD    CHECK (good_quantity >= 0),
    CONSTRAINT CK_REPORT_VERSION_DEFECT  CHECK (defect_quantity >= 0)
);
GO


-- ---------------------------------------------------------------------
-- CheckRuns : הרצת בדיקה (3.1.9). הוספה בלבד
-- ---------------------------------------------------------------------
CREATE TABLE CheckRuns (
    check_run_id           INT       NOT NULL,
    run_at                 DATETIME2 NOT NULL,
    -- טווח reportDate של הדיווחים שנבדקו בפועל, בשני מצבי ההרצה (FR-2.1).
    from_date              DATE      NOT NULL,
    to_date                DATE      NOT NULL,
    checked_reports_count  INT       NOT NULL,
    run_by_user_id         INT       NOT NULL,   -- runBy (קשר 15)
    -- "חריגות חדשות" ו"חריגות שתוקנו" אינן עמודות: נגזרות ב-C# לפי detected_in / closed_in ב-ExceptionRecords.
    CONSTRAINT PK_CHECK_RUN       PRIMARY KEY (check_run_id),
    CONSTRAINT FK_CHECK_RUN_USER  FOREIGN KEY (run_by_user_id) REFERENCES Users(user_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_CHECK_RUN_RANGE CHECK (from_date <= to_date),
    CONSTRAINT CK_CHECK_RUN_COUNT CHECK (checked_reports_count >= 0)
);
GO


-- ---------------------------------------------------------------------
-- ExceptionRecords : חריגה (3.1.10). בקוד ובמסד השם הוא ExceptionRecord (התנגשות עם System.Exception)
-- ---------------------------------------------------------------------
CREATE TABLE ExceptionRecords (
    exception_record_id         INT           NOT NULL,
    production_report_id        INT           NOT NULL,   -- קשר 10. הפק"ע מגיעה דרך הדיווח, ואין עמודת פק"ע (החלטה מאושרת)
    check_type                  NVARCHAR(20)  NOT NULL,   -- תוספת מאושרת: המילון ו-FR-2.6; CheckType
    threshold_id                INT           NOT NULL,   -- קשר 11: הסף המפורט ביותר שהתאים (BR-4)
    gap_description             NVARCHAR(MAX) NOT NULL,
    detected_at                 DATETIME2     NOT NULL,   -- מועד הייבוא הראשון של הדיווח (המילון, FR-10)
    detected_in_check_run_id    INT           NOT NULL,   -- detectedIn (קשר 13)
    status                      NVARCHAR(20)  NOT NULL,   -- ExceptionStatus
    closed_in_check_run_id      INT           NULL,       -- closedIn (קשר 14): רק בסטטוס Fixed (BR-6)
    negligible_reason           NVARCHAR(MAX) NULL,       -- חובה בסטטוס Negligible: נאכף ב-C# (BR-7)
    marked_by_user_id           INT           NULL,       -- markedBy (קשר 12): רק בסטטוס Negligible
    closed_at                   DATETIME2     NULL,       -- Fixed: מועד הייבוא של השורה המתוקנת. Negligible: מועד הסימון
    -- "זמן טיפול" אינו עמודה: נגזר ב-C# (ימים בין closed_at ל-detected_at).
    CONSTRAINT PK_EXCEPTION_RECORD       PRIMARY KEY (exception_record_id),
    -- FR-2.6: חריגה אחת לכל דיווח וסוג בדיקה, בכל סטטוס. מגבלה ידועה: דיווח שתוקן ואז הורע שוב לא יסומן מחדש.
    CONSTRAINT UQ_EXCEPTION_RECORD_REPORT_TYPE UNIQUE (production_report_id, check_type),
    CONSTRAINT FK_EXCEPTION_RECORD_REPORT    FOREIGN KEY (production_report_id) REFERENCES ProductionReports(production_report_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_EXCEPTION_RECORD_THRESHOLD FOREIGN KEY (threshold_id) REFERENCES Thresholds(threshold_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_EXCEPTION_RECORD_DETECTED  FOREIGN KEY (detected_in_check_run_id) REFERENCES CheckRuns(check_run_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_EXCEPTION_RECORD_CLOSED    FOREIGN KEY (closed_in_check_run_id) REFERENCES CheckRuns(check_run_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_EXCEPTION_RECORD_USER      FOREIGN KEY (marked_by_user_id) REFERENCES Users(user_id)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_EXCEPTION_RECORD_CHECK_TYPE CHECK (check_type IN (N'QuantityGap', N'StageSkip', N'MaxDuration', N'MinDuration')),
    CONSTRAINT CK_EXCEPTION_RECORD_STATUS     CHECK (status IN (N'Open', N'Fixed', N'Negligible'))
);
GO
