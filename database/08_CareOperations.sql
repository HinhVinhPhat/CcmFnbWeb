/* =====================================================================
   File 8/8: Care operations (M15)
     - Customer care score history (a snapshot per customer per day)
     - "Upcoming" alerts (a planned task due in the next 3 days)
     - An admin screen (CARE_RULE / CARE_POLICY / SLA_POLICY) has no SQL of its own; the
       tables come from file 07.

   Requires file 07 (vw_CustomerHealth, vw_CareAlerts, sp_RunCareJobs).
   Safe to run again: the tables are created only when missing; the views and procedures
   are re-created. Running it twice never duplicates a snapshot (the procedure deletes the
   rows of the day before writing them back).
   ===================================================================== */
USE CcmFnbDB;
GO
SET NOCOUNT ON;
GO

/* ====================== 1. NEW TABLES ====================== */

-- 1a. Daily history of the care score. vw_CustomerHealth is a live calculation, so this table
--     keeps what it looked like on a given day and lets /care/insights show a trend.
IF OBJECT_ID(N'dbo.CUSTOMER_HEALTH_SNAPSHOT', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CUSTOMER_HEALTH_SNAPSHOT
    (
        SnapshotID      INT IDENTITY(1,1) NOT NULL,
        CustomerID      INT               NOT NULL,
        SnapshotDate    DATE              NOT NULL,
        HealthScore     INT               NOT NULL,
        HealthStatus    NVARCHAR(20)      NOT NULL,
        RecencyPart     INT               NOT NULL,   -- max 35
        SatisfactionPart INT              NOT NULL,   -- max 35
        FeedbackPart    INT               NOT NULL,   -- max 30
        CreatedTime     DATETIME          NOT NULL CONSTRAINT DF_CustomerHealthSnapshot_Created DEFAULT (GETDATE()),
        CONSTRAINT PK_CustomerHealthSnapshot PRIMARY KEY (SnapshotID),
        CONSTRAINT FK_CustomerHealthSnapshot_Customer FOREIGN KEY (CustomerID) REFERENCES dbo.CUSTOMER (CustomerID),
        CONSTRAINT UQ_CustomerHealthSnapshot_Day UNIQUE (CustomerID, SnapshotDate),
        CONSTRAINT CHK_CustomerHealthSnapshot_Score CHECK (HealthScore >= 0 AND HealthScore <= 100),
        CONSTRAINT CHK_CustomerHealthSnapshot_Status CHECK (HealthStatus IN (N'Good', N'Watch', N'AtRisk'))
    );
END;
GO

/* ====================== 2. VIEWS ====================== */

-- Everything that should show on a staff member's bell, one row per item (no notification table).
--   CareOverdue / CareToday : planned tasks of that employee
--   CareUpcoming            : planned tasks of that employee due in the next 3 days (M15)
--   FeedbackOverdue         : open feedback past its due date; Level = EscalationLevel
--                             (managers: filter Level = 2; EmployeeID NULL = nobody assigned yet)
CREATE OR ALTER VIEW dbo.vw_CareAlerts
AS
SELECT t.AssignedEmployeeID AS EmployeeID,
       CASE WHEN t.ScheduledDate < CAST(GETDATE() AS DATE) THEN N'CareOverdue' ELSE N'CareToday' END AS AlertType,
       N'CARE' AS RefTable, t.CareID AS RefID, t.ScheduledDate AS AlertDate, CAST(0 AS TINYINT) AS Level
FROM dbo.vw_MyCareTasks t
WHERE t.ScheduledDate <= CAST(GETDATE() AS DATE)
UNION ALL
SELECT t.AssignedEmployeeID, N'CareUpcoming', N'CARE', t.CareID, t.ScheduledDate, CAST(0 AS TINYINT)
FROM dbo.vw_MyCareTasks t
WHERE t.ScheduledDate > CAST(GETDATE() AS DATE)
  AND t.ScheduledDate <= DATEADD(DAY, 3, CAST(GETDATE() AS DATE))
UNION ALL
SELECT f.EmployeeID, N'FeedbackOverdue', N'FEEDBACK', f.FeedbackID, f.DueDate, f.EscalationLevel
FROM dbo.vw_FeedbackSla f
WHERE f.IsOverdue = 1;
GO

-- The live care score plus the trend it has against the last snapshot taken before today.
-- A customer whose history started today has no previous snapshot, so ScoreChange is NULL and
-- the page shows "no data yet" instead of a fake 0.
CREATE OR ALTER VIEW dbo.vw_CustomerHealthTrend
AS
SELECT h.CustomerID, h.CustomerName, h.OwnerEmployeeID,
       h.RecencyPart, h.SatisfactionPart, h.FeedbackPart,
       h.HealthScore, h.HealthStatus,
       lt.SnapshotDate AS LastSnapshotDate,
       pr.SnapshotDate AS PreviousSnapshotDate,
       pr.HealthScore  AS PreviousScore,
       CASE WHEN pr.HealthScore IS NULL THEN NULL ELSE h.HealthScore - pr.HealthScore END AS ScoreChange
FROM dbo.vw_CustomerHealth h
OUTER APPLY (SELECT TOP 1 s.SnapshotDate
             FROM dbo.CUSTOMER_HEALTH_SNAPSHOT s
             WHERE s.CustomerID = h.CustomerID
             ORDER BY s.SnapshotDate DESC) lt
OUTER APPLY (SELECT TOP 1 s.SnapshotDate, s.HealthScore
             FROM dbo.CUSTOMER_HEALTH_SNAPSHOT s
             WHERE s.CustomerID = h.CustomerID
               AND s.SnapshotDate < CAST(GETDATE() AS DATE)
             ORDER BY s.SnapshotDate DESC) pr;
GO

/* ====================== 3. PROCEDURES ====================== */

-- Take today's picture of every active customer's care score. Idempotent: running it again on the
-- same day replaces that day's rows instead of adding a second set.
CREATE OR ALTER PROCEDURE dbo.sp_SnapshotCustomerHealth
    @SnapshotDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @SnapshotDate = ISNULL(@SnapshotDate, CAST(GETDATE() AS DATE));

    DELETE FROM dbo.CUSTOMER_HEALTH_SNAPSHOT WHERE SnapshotDate = @SnapshotDate;

    INSERT INTO dbo.CUSTOMER_HEALTH_SNAPSHOT
        (CustomerID, SnapshotDate, HealthScore, HealthStatus, RecencyPart, SatisfactionPart, FeedbackPart)
    SELECT CustomerID, @SnapshotDate, HealthScore, HealthStatus, RecencyPart, SatisfactionPart, FeedbackPart
    FROM dbo.vw_CustomerHealth;

    SELECT @@ROWCOUNT AS RowsSaved;
END;
GO

-- The care job (called from the hosted service at start-up and every 24 hours). Re-created here so
-- the daily run also records the score history; everything else is unchanged from file 07.
CREATE OR ALTER PROCEDURE dbo.sp_RunCareJobs
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_GenerateCareTasks;
    EXEC dbo.sp_EscalateOverdueFeedback;
    EXEC dbo.sp_SnapshotCustomerHealth;
END;
GO

/* ====================== 4. PERMISSIONS ====================== */
-- role_Manager already has everything through GRANT ... ON SCHEMA::dbo (file 02), new objects included.

GRANT SELECT ON dbo.CUSTOMER_HEALTH_SNAPSHOT TO role_Sales, role_Support;
GRANT SELECT ON dbo.vw_CustomerHealthTrend  TO role_Sales, role_Support;
GO

/* ====================== 5. SMOKE TEST (optional - uncomment and run by hand) ======================
-- 1. Snapshot twice on the same day: still one row per customer.
EXEC dbo.sp_SnapshotCustomerHealth;
EXEC dbo.sp_SnapshotCustomerHealth;
SELECT SnapshotDate, COUNT(*) AS Customers FROM dbo.CUSTOMER_HEALTH_SNAPSHOT GROUP BY SnapshotDate;

-- 2. Trend view: ScoreChange is NULL until a previous day exists.
SELECT TOP 20 * FROM dbo.vw_CustomerHealthTrend ORDER BY HealthScore;

-- 3. Upcoming alerts: move a planned task to tomorrow, then look for CareUpcoming.
SELECT * FROM dbo.vw_CareAlerts WHERE AlertType = N'CareUpcoming';
*/
