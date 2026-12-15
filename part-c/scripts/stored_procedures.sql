-- =====================================================================
-- stored_procedures.sql : פרוצדורות CRUD מכניות לכל טבלה ב-create_database.sql
-- =====================================================================
-- מוסכמות (CLAUDE.md, Part 1):
--   * רק שמירה וטעינה של שורות. אין תנאים, חישובים, GROUP BY, JOIN או עדכון של טבלה אחרת.
--     חוקים, דוחות ופעולות על כמה ישויות נכתבים ב-C# (שלב 5).
--   * המפתח הראשי מוקצה ב-C# (getNextXYZId) ומגיע כפרמטר ראשון. אין SCOPE_IDENTITY() ואין החזרת מזהה.
--   * שם פרמטר = שם העמודה (@<column>). לשדה שיכול להיות ריק מעבירים DBNull.Value.
--   * sp_<entity>_create / _update / _delete / _get_all / _get_by_id.
--   * CREATE OR ALTER: אפשר להריץ שוב בלי לשבור. אין USE (Azure SQL).
--   * כל פרוצדורה היא באץ' נפרד: CREATE PROCEDURE חייב להיות הפקודה הראשונה בבאץ'.
--     בהרצה דרך ה-MCP שולחים כל פרוצדורה בקריאה נפרדת (בלי שורות GO).
--
-- NFR-3 (אין מחיקת היסטוריה): sp_<entity>_update ו-sp_<entity>_delete של טבלאות הוספה-בלבד
-- (ImportFiles, ProductionReports, ReportVersions, CheckRuns, ExceptionRecords) קיימות להשלמה מכנית בלבד.
-- מחלקות הישות ב-C# אינן קוראות להן, ואין מסך שמוחק או מעדכן אותן ידנית. מחיקה קיימת רק
-- היכן שהדרישות מתירות: Thresholds (FR-14.4.1) ו-Users (FR-15.4.1).
-- =====================================================================


-- ---------------------------------------------------------------------
-- Users
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE sp_user_create
    @user_id INT,
    @full_name NVARCHAR(50),
    @username NVARCHAR(50),
    @password_hash NVARCHAR(200),
    @role NVARCHAR(20),
    @is_system_admin BIT,
    @email NVARCHAR(100),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Users (user_id, full_name, username, password_hash, role, is_system_admin, email, status)
    VALUES (@user_id, @full_name, @username, @password_hash, @role, @is_system_admin, @email, @status);
END
GO

CREATE OR ALTER PROCEDURE sp_user_update
    @user_id INT,
    @full_name NVARCHAR(50),
    @username NVARCHAR(50),
    @password_hash NVARCHAR(200),
    @role NVARCHAR(20),
    @is_system_admin BIT,
    @email NVARCHAR(100),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Users
    SET full_name = @full_name,
        username = @username,
        password_hash = @password_hash,
        role = @role,
        is_system_admin = @is_system_admin,
        email = @email,
        status = @status
    WHERE user_id = @user_id;
END
GO

CREATE OR ALTER PROCEDURE sp_user_delete
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Users
    WHERE user_id = @user_id;
END
GO

CREATE OR ALTER PROCEDURE sp_user_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, username, password_hash, role, is_system_admin, email, status
    FROM Users
    ORDER BY user_id;
END
GO

CREATE OR ALTER PROCEDURE sp_user_get_by_id
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT user_id, full_name, username, password_hash, role, is_system_admin, email, status
    FROM Users
    WHERE user_id = @user_id;
END
GO


-- ---------------------------------------------------------------------
-- PlantTypes
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE sp_plant_type_create
    @plant_type_id INT,
    @name NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO PlantTypes (plant_type_id, name)
    VALUES (@plant_type_id, @name);
END
GO

CREATE OR ALTER PROCEDURE sp_plant_type_update
    @plant_type_id INT,
    @name NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE PlantTypes
    SET name = @name
    WHERE plant_type_id = @plant_type_id;
END
GO

CREATE OR ALTER PROCEDURE sp_plant_type_delete
    @plant_type_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM PlantTypes
    WHERE plant_type_id = @plant_type_id;
END
GO

CREATE OR ALTER PROCEDURE sp_plant_type_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT plant_type_id, name
    FROM PlantTypes
    ORDER BY plant_type_id;
END
GO

CREATE OR ALTER PROCEDURE sp_plant_type_get_by_id
    @plant_type_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT plant_type_id, name
    FROM PlantTypes
    WHERE plant_type_id = @plant_type_id;
END
GO


-- ---------------------------------------------------------------------
-- Workers
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE sp_worker_create
    @worker_id INT,
    @device_id NVARCHAR(50),
    @worker_name NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Workers (worker_id, device_id, worker_name)
    VALUES (@worker_id, @device_id, @worker_name);
END
GO

CREATE OR ALTER PROCEDURE sp_worker_update
    @worker_id INT,
    @device_id NVARCHAR(50),
    @worker_name NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Workers
    SET device_id = @device_id,
        worker_name = @worker_name
    WHERE worker_id = @worker_id;
END
GO

CREATE OR ALTER PROCEDURE sp_worker_delete
    @worker_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Workers
    WHERE worker_id = @worker_id;
END
GO

CREATE OR ALTER PROCEDURE sp_worker_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT worker_id, device_id, worker_name
    FROM Workers
    ORDER BY worker_id;
END
GO

CREATE OR ALTER PROCEDURE sp_worker_get_by_id
    @worker_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT worker_id, device_id, worker_name
    FROM Workers
    WHERE worker_id = @worker_id;
END
GO


-- ---------------------------------------------------------------------
-- ImportFiles
-- ---------------------------------------------------------------------
-- שים לב (NFR-3): ImportFiles: הוספה בלבד (3.1.1). update ו-delete להשלמה מכנית בלבד; ה-C# אינו קורא להן.

CREATE OR ALTER PROCEDURE sp_import_file_create
    @import_file_id INT,
    @file_name NVARCHAR(200),
    @imported_at DATETIME2,
    @imported_by_user_id INT,
    @reports_from DATE,
    @reports_to DATE,
    @corrected_rows_count INT,
    @identical_rows_count INT,
    @rejected_rows_count INT,
    @error_details NVARCHAR(MAX),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ImportFiles (import_file_id, file_name, imported_at, imported_by_user_id, reports_from, reports_to, corrected_rows_count, identical_rows_count, rejected_rows_count, error_details, status)
    VALUES (@import_file_id, @file_name, @imported_at, @imported_by_user_id, @reports_from, @reports_to, @corrected_rows_count, @identical_rows_count, @rejected_rows_count, @error_details, @status);
END
GO

CREATE OR ALTER PROCEDURE sp_import_file_update
    @import_file_id INT,
    @file_name NVARCHAR(200),
    @imported_at DATETIME2,
    @imported_by_user_id INT,
    @reports_from DATE,
    @reports_to DATE,
    @corrected_rows_count INT,
    @identical_rows_count INT,
    @rejected_rows_count INT,
    @error_details NVARCHAR(MAX),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE ImportFiles
    SET file_name = @file_name,
        imported_at = @imported_at,
        imported_by_user_id = @imported_by_user_id,
        reports_from = @reports_from,
        reports_to = @reports_to,
        corrected_rows_count = @corrected_rows_count,
        identical_rows_count = @identical_rows_count,
        rejected_rows_count = @rejected_rows_count,
        error_details = @error_details,
        status = @status
    WHERE import_file_id = @import_file_id;
END
GO

CREATE OR ALTER PROCEDURE sp_import_file_delete
    @import_file_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ImportFiles
    WHERE import_file_id = @import_file_id;
END
GO

CREATE OR ALTER PROCEDURE sp_import_file_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT import_file_id, file_name, imported_at, imported_by_user_id, reports_from, reports_to, corrected_rows_count, identical_rows_count, rejected_rows_count, error_details, status
    FROM ImportFiles
    ORDER BY import_file_id;
END
GO

CREATE OR ALTER PROCEDURE sp_import_file_get_by_id
    @import_file_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT import_file_id, file_name, imported_at, imported_by_user_id, reports_from, reports_to, corrected_rows_count, identical_rows_count, rejected_rows_count, error_details, status
    FROM ImportFiles
    WHERE import_file_id = @import_file_id;
END
GO


-- ---------------------------------------------------------------------
-- Thresholds
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE sp_threshold_create
    @threshold_id INT,
    @check_type NVARCHAR(20),
    @plant_type_id INT,
    @stage NVARCHAR(20),
    @threshold_value DECIMAL(10,2),
    @effective_from DATETIME2,
    @note NVARCHAR(MAX),
    @updated_by_user_id INT,
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO Thresholds (threshold_id, check_type, plant_type_id, stage, threshold_value, effective_from, note, updated_by_user_id, status)
    VALUES (@threshold_id, @check_type, @plant_type_id, @stage, @threshold_value, @effective_from, @note, @updated_by_user_id, @status);
END
GO

CREATE OR ALTER PROCEDURE sp_threshold_update
    @threshold_id INT,
    @check_type NVARCHAR(20),
    @plant_type_id INT,
    @stage NVARCHAR(20),
    @threshold_value DECIMAL(10,2),
    @effective_from DATETIME2,
    @note NVARCHAR(MAX),
    @updated_by_user_id INT,
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Thresholds
    SET check_type = @check_type,
        plant_type_id = @plant_type_id,
        stage = @stage,
        threshold_value = @threshold_value,
        effective_from = @effective_from,
        note = @note,
        updated_by_user_id = @updated_by_user_id,
        status = @status
    WHERE threshold_id = @threshold_id;
END
GO

CREATE OR ALTER PROCEDURE sp_threshold_delete
    @threshold_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM Thresholds
    WHERE threshold_id = @threshold_id;
END
GO

CREATE OR ALTER PROCEDURE sp_threshold_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT threshold_id, check_type, plant_type_id, stage, threshold_value, effective_from, note, updated_by_user_id, status
    FROM Thresholds
    ORDER BY threshold_id;
END
GO

CREATE OR ALTER PROCEDURE sp_threshold_get_by_id
    @threshold_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT threshold_id, check_type, plant_type_id, stage, threshold_value, effective_from, note, updated_by_user_id, status
    FROM Thresholds
    WHERE threshold_id = @threshold_id;
END
GO


-- ---------------------------------------------------------------------
-- WorkOrders
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE sp_work_order_create
    @work_order_id INT,
    @work_order_number NVARCHAR(50),
    @plant_type_id INT,
    @strain_name NVARCHAR(50),
    @planned_quantity INT,
    @location NVARCHAR(50),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO WorkOrders (work_order_id, work_order_number, plant_type_id, strain_name, planned_quantity, location, status)
    VALUES (@work_order_id, @work_order_number, @plant_type_id, @strain_name, @planned_quantity, @location, @status);
END
GO

CREATE OR ALTER PROCEDURE sp_work_order_update
    @work_order_id INT,
    @work_order_number NVARCHAR(50),
    @plant_type_id INT,
    @strain_name NVARCHAR(50),
    @planned_quantity INT,
    @location NVARCHAR(50),
    @status NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE WorkOrders
    SET work_order_number = @work_order_number,
        plant_type_id = @plant_type_id,
        strain_name = @strain_name,
        planned_quantity = @planned_quantity,
        location = @location,
        status = @status
    WHERE work_order_id = @work_order_id;
END
GO

CREATE OR ALTER PROCEDURE sp_work_order_delete
    @work_order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM WorkOrders
    WHERE work_order_id = @work_order_id;
END
GO

CREATE OR ALTER PROCEDURE sp_work_order_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT work_order_id, work_order_number, plant_type_id, strain_name, planned_quantity, location, status
    FROM WorkOrders
    ORDER BY work_order_id;
END
GO

CREATE OR ALTER PROCEDURE sp_work_order_get_by_id
    @work_order_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT work_order_id, work_order_number, plant_type_id, strain_name, planned_quantity, location, status
    FROM WorkOrders
    WHERE work_order_id = @work_order_id;
END
GO


-- ---------------------------------------------------------------------
-- ProductionReports
-- ---------------------------------------------------------------------
-- שים לב (NFR-3): ProductionReports: ההיסטוריה אינה נמחקת (NFR-3); שינוי רק דרך ייבוא (BR-2). update ו-delete להשלמה מכנית בלבד; ה-C# אינו קורא להן.

CREATE OR ALTER PROCEDURE sp_production_report_create
    @production_report_id INT,
    @report_id NVARCHAR(50),
    @work_order_id INT,
    @worker_id INT,
    @stage NVARCHAR(20),
    @report_date DATE,
    @start_time TIME(0),
    @end_time TIME(0),
    @good_quantity INT,
    @defect_quantity INT,
    @defect_reason NVARCHAR(200),
    @first_import_file_id INT,
    @last_import_file_id INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ProductionReports (production_report_id, report_id, work_order_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason, first_import_file_id, last_import_file_id)
    VALUES (@production_report_id, @report_id, @work_order_id, @worker_id, @stage, @report_date, @start_time, @end_time, @good_quantity, @defect_quantity, @defect_reason, @first_import_file_id, @last_import_file_id);
END
GO

CREATE OR ALTER PROCEDURE sp_production_report_update
    @production_report_id INT,
    @report_id NVARCHAR(50),
    @work_order_id INT,
    @worker_id INT,
    @stage NVARCHAR(20),
    @report_date DATE,
    @start_time TIME(0),
    @end_time TIME(0),
    @good_quantity INT,
    @defect_quantity INT,
    @defect_reason NVARCHAR(200),
    @first_import_file_id INT,
    @last_import_file_id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE ProductionReports
    SET report_id = @report_id,
        work_order_id = @work_order_id,
        worker_id = @worker_id,
        stage = @stage,
        report_date = @report_date,
        start_time = @start_time,
        end_time = @end_time,
        good_quantity = @good_quantity,
        defect_quantity = @defect_quantity,
        defect_reason = @defect_reason,
        first_import_file_id = @first_import_file_id,
        last_import_file_id = @last_import_file_id
    WHERE production_report_id = @production_report_id;
END
GO

CREATE OR ALTER PROCEDURE sp_production_report_delete
    @production_report_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ProductionReports
    WHERE production_report_id = @production_report_id;
END
GO

CREATE OR ALTER PROCEDURE sp_production_report_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT production_report_id, report_id, work_order_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason, first_import_file_id, last_import_file_id
    FROM ProductionReports
    ORDER BY production_report_id;
END
GO

CREATE OR ALTER PROCEDURE sp_production_report_get_by_id
    @production_report_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT production_report_id, report_id, work_order_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason, first_import_file_id, last_import_file_id
    FROM ProductionReports
    WHERE production_report_id = @production_report_id;
END
GO


-- ---------------------------------------------------------------------
-- ReportVersions
-- ---------------------------------------------------------------------
-- שים לב (NFR-3): ReportVersions: הוספה בלבד (3.1.4, NFR-3). update ו-delete להשלמה מכנית בלבד; ה-C# אינו קורא להן.

CREATE OR ALTER PROCEDURE sp_report_version_create
    @report_version_id INT,
    @production_report_id INT,
    @version_number INT,
    @import_file_id INT,
    @worker_id INT,
    @stage NVARCHAR(20),
    @report_date DATE,
    @start_time TIME(0),
    @end_time TIME(0),
    @good_quantity INT,
    @defect_quantity INT,
    @defect_reason NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ReportVersions (report_version_id, production_report_id, version_number, import_file_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason)
    VALUES (@report_version_id, @production_report_id, @version_number, @import_file_id, @worker_id, @stage, @report_date, @start_time, @end_time, @good_quantity, @defect_quantity, @defect_reason);
END
GO

CREATE OR ALTER PROCEDURE sp_report_version_update
    @report_version_id INT,
    @production_report_id INT,
    @version_number INT,
    @import_file_id INT,
    @worker_id INT,
    @stage NVARCHAR(20),
    @report_date DATE,
    @start_time TIME(0),
    @end_time TIME(0),
    @good_quantity INT,
    @defect_quantity INT,
    @defect_reason NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE ReportVersions
    SET production_report_id = @production_report_id,
        version_number = @version_number,
        import_file_id = @import_file_id,
        worker_id = @worker_id,
        stage = @stage,
        report_date = @report_date,
        start_time = @start_time,
        end_time = @end_time,
        good_quantity = @good_quantity,
        defect_quantity = @defect_quantity,
        defect_reason = @defect_reason
    WHERE report_version_id = @report_version_id;
END
GO

CREATE OR ALTER PROCEDURE sp_report_version_delete
    @report_version_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ReportVersions
    WHERE report_version_id = @report_version_id;
END
GO

CREATE OR ALTER PROCEDURE sp_report_version_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT report_version_id, production_report_id, version_number, import_file_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason
    FROM ReportVersions
    ORDER BY report_version_id;
END
GO

CREATE OR ALTER PROCEDURE sp_report_version_get_by_id
    @report_version_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT report_version_id, production_report_id, version_number, import_file_id, worker_id, stage, report_date, start_time, end_time, good_quantity, defect_quantity, defect_reason
    FROM ReportVersions
    WHERE report_version_id = @report_version_id;
END
GO


-- ---------------------------------------------------------------------
-- CheckRuns
-- ---------------------------------------------------------------------
-- שים לב (NFR-3): CheckRuns: הוספה בלבד (3.1.9). update ו-delete להשלמה מכנית בלבד; ה-C# אינו קורא להן.

CREATE OR ALTER PROCEDURE sp_check_run_create
    @check_run_id INT,
    @run_at DATETIME2,
    @from_date DATE,
    @to_date DATE,
    @checked_reports_count INT,
    @run_by_user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO CheckRuns (check_run_id, run_at, from_date, to_date, checked_reports_count, run_by_user_id)
    VALUES (@check_run_id, @run_at, @from_date, @to_date, @checked_reports_count, @run_by_user_id);
END
GO

CREATE OR ALTER PROCEDURE sp_check_run_update
    @check_run_id INT,
    @run_at DATETIME2,
    @from_date DATE,
    @to_date DATE,
    @checked_reports_count INT,
    @run_by_user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE CheckRuns
    SET run_at = @run_at,
        from_date = @from_date,
        to_date = @to_date,
        checked_reports_count = @checked_reports_count,
        run_by_user_id = @run_by_user_id
    WHERE check_run_id = @check_run_id;
END
GO

CREATE OR ALTER PROCEDURE sp_check_run_delete
    @check_run_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM CheckRuns
    WHERE check_run_id = @check_run_id;
END
GO

CREATE OR ALTER PROCEDURE sp_check_run_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT check_run_id, run_at, from_date, to_date, checked_reports_count, run_by_user_id
    FROM CheckRuns
    ORDER BY check_run_id;
END
GO

CREATE OR ALTER PROCEDURE sp_check_run_get_by_id
    @check_run_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT check_run_id, run_at, from_date, to_date, checked_reports_count, run_by_user_id
    FROM CheckRuns
    WHERE check_run_id = @check_run_id;
END
GO


-- ---------------------------------------------------------------------
-- ExceptionRecords
-- ---------------------------------------------------------------------
-- שים לב (NFR-3): ExceptionRecords: ההיסטוריה אינה נמחקת (NFR-3). update ו-delete להשלמה מכנית בלבד; ה-C# אינו קורא להן.

CREATE OR ALTER PROCEDURE sp_exception_record_create
    @exception_record_id INT,
    @production_report_id INT,
    @check_type NVARCHAR(20),
    @threshold_id INT,
    @gap_description NVARCHAR(MAX),
    @detected_at DATETIME2,
    @detected_in_check_run_id INT,
    @status NVARCHAR(20),
    @closed_in_check_run_id INT,
    @negligible_reason NVARCHAR(MAX),
    @marked_by_user_id INT,
    @closed_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ExceptionRecords (exception_record_id, production_report_id, check_type, threshold_id, gap_description, detected_at, detected_in_check_run_id, status, closed_in_check_run_id, negligible_reason, marked_by_user_id, closed_at)
    VALUES (@exception_record_id, @production_report_id, @check_type, @threshold_id, @gap_description, @detected_at, @detected_in_check_run_id, @status, @closed_in_check_run_id, @negligible_reason, @marked_by_user_id, @closed_at);
END
GO

CREATE OR ALTER PROCEDURE sp_exception_record_update
    @exception_record_id INT,
    @production_report_id INT,
    @check_type NVARCHAR(20),
    @threshold_id INT,
    @gap_description NVARCHAR(MAX),
    @detected_at DATETIME2,
    @detected_in_check_run_id INT,
    @status NVARCHAR(20),
    @closed_in_check_run_id INT,
    @negligible_reason NVARCHAR(MAX),
    @marked_by_user_id INT,
    @closed_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE ExceptionRecords
    SET production_report_id = @production_report_id,
        check_type = @check_type,
        threshold_id = @threshold_id,
        gap_description = @gap_description,
        detected_at = @detected_at,
        detected_in_check_run_id = @detected_in_check_run_id,
        status = @status,
        closed_in_check_run_id = @closed_in_check_run_id,
        negligible_reason = @negligible_reason,
        marked_by_user_id = @marked_by_user_id,
        closed_at = @closed_at
    WHERE exception_record_id = @exception_record_id;
END
GO

CREATE OR ALTER PROCEDURE sp_exception_record_delete
    @exception_record_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM ExceptionRecords
    WHERE exception_record_id = @exception_record_id;
END
GO

CREATE OR ALTER PROCEDURE sp_exception_record_get_all
AS
BEGIN
    SET NOCOUNT ON;
    SELECT exception_record_id, production_report_id, check_type, threshold_id, gap_description, detected_at, detected_in_check_run_id, status, closed_in_check_run_id, negligible_reason, marked_by_user_id, closed_at
    FROM ExceptionRecords
    ORDER BY exception_record_id;
END
GO

CREATE OR ALTER PROCEDURE sp_exception_record_get_by_id
    @exception_record_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT exception_record_id, production_report_id, check_type, threshold_id, gap_description, detected_at, detected_in_check_run_id, status, closed_in_check_run_id, negligible_reason, marked_by_user_id, closed_at
    FROM ExceptionRecords
    WHERE exception_record_id = @exception_record_id;
END
GO
