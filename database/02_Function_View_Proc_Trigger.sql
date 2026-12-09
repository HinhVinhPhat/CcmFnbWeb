/* =====================================================================
   File 2/5: Functions, Views, Stored Procedures, Triggers, Roles
   Chủ đề: Quán ăn Phố Xanh - hệ thống chăm sóc khách hàng (bỏ hợp đồng,
   hóa đơn, sản phẩm, yêu cầu dịch vụ; khách hàng chỉ là cá nhân).
   Run after 01_CreateTables.sql and BEFORE 03_SampleData.sql. Requires SQL Server 2016+.

   Error codes used with THROW in this file:
     50002 Feedback not found                  50015 Invalid date
     50003 Employee not found                  50022 Invalid customer account
     50004 Feedback not assigned               50025 Care type / satisfaction rule violated
     50006 Invalid customer                    50026 Invalid care type
     50007 Invalid employee                    50030 Customer account already exists
     50012 Invalid feedback status             50031 Email already belongs to a customer
     50032 FAQ not found                       50034 Feedback is already closed
     50035 Invalid feedback step
   ===================================================================== */
USE CcmFnbDB;
GO

/* ====================== FUNCTIONS ====================== */

-- Age of a customer (NULL if there is no date of birth)
CREATE OR ALTER FUNCTION dbo.fn_CustomerAge (@CustomerID INT)
RETURNS INT
AS
BEGIN
    DECLARE @DateOfBirth DATE, @Age INT;
    SELECT @DateOfBirth = DateOfBirth FROM CUSTOMER WHERE CustomerID = @CustomerID;
    IF @DateOfBirth IS NULL RETURN NULL;
    SET @Age = DATEDIFF(YEAR, @DateOfBirth, GETDATE());
    IF DATEADD(YEAR, @Age, @DateOfBirth) > CAST(GETDATE() AS DATE) SET @Age -= 1;
    RETURN @Age;
END;
GO

/* ====================== VIEWS ====================== */

-- Unresolved feedback (queries should ORDER BY Priority, DueDate)
CREATE OR ALTER VIEW dbo.vw_OpenFeedback
AS
SELECT p.FeedbackID, p.CustomerID, k.CustomerName, p.FeedbackType, p.Content,
       p.Priority,
       CASE p.Priority WHEN 1 THEN N'High' WHEN 2 THEN N'Medium' ELSE N'Low' END AS PriorityName,
       p.FeedbackStatus, p.EmployeeID, n.FullName, p.CreatedTime, p.DueDate,
       p.CauseCategory, p.Resolution, p.RespondedToCustomer, p.EscalatedTime,
       CASE WHEN p.EscalatedTime IS NOT NULL THEN 1 ELSE 0 END AS IsEscalated,
       CASE WHEN p.DueDate < CAST(GETDATE() AS DATE) THEN 1 ELSE 0 END AS IsOverdue
FROM FEEDBACK p
JOIN CUSTOMER k ON k.CustomerID = p.CustomerID
LEFT JOIN EMPLOYEE n ON n.EmployeeID = p.EmployeeID
WHERE p.FeedbackStatus IN (N'New', N'InProgress');
GO

-- One row per customer with the numbers the customer list and the care report need
-- (replaces the old revenue view - the restaurant no longer stores money data)
CREATE OR ALTER VIEW dbo.vw_CustomerOverview
AS
SELECT k.CustomerID, k.CustomerName, k.Email, k.Phone, k.Gender, k.DateOfBirth,
       k.Address, k.ProvinceCode, k.WardCode, k.Source, k.CreatedDate,
       k.OwnerEmployeeID, n.FullName AS OwnerName, k.IsActive,
       (SELECT COUNT(*) FROM CONTACT c WHERE c.CustomerID = k.CustomerID)            AS ContactCount,
       (SELECT COUNT(*) FROM CARE c WHERE c.CustomerID = k.CustomerID AND c.CareDate IS NOT NULL) AS CareCount,
       (SELECT COUNT(*) FROM FEEDBACK f WHERE f.CustomerID = k.CustomerID)           AS FeedbackCount,
       (SELECT COUNT(*) FROM FEEDBACK f WHERE f.CustomerID = k.CustomerID
                                          AND f.FeedbackStatus IN (N'New', N'InProgress')) AS OpenFeedbackCount,
       (SELECT MAX(c.ContactTime) FROM CONTACT c WHERE c.CustomerID = k.CustomerID)  AS LastContactTime,
       (SELECT MAX(c.CareDate) FROM CARE c WHERE c.CustomerID = k.CustomerID)        AS LastCareDate
FROM CUSTOMER k
LEFT JOIN EMPLOYEE n ON n.EmployeeID = k.OwnerEmployeeID;
GO

-- Application settings at system scope (EmployeeID IS NULL) - what an anonymous visitor and the
-- settings page read. At most one row per key, guaranteed by UQ_Settings_Scope.
CREATE OR ALTER VIEW dbo.vw_SystemSettings
AS
SELECT s.SettingKey, s.SettingValue, s.DataType, s.Category, s.Description, s.UpdatedDate
FROM SETTINGS s
WHERE s.EmployeeID IS NULL;
GO

-- The settings an employee really gets: the personal row wins, the system default is the fallback.
CREATE OR ALTER VIEW dbo.vw_EffectiveSettings
AS
SELECT n.EmployeeID, n.FullName, n.DepartmentID,
       d.SettingKey,
       ISNULL(s.SettingValue, d.SettingValue) AS SettingValue,
       CASE WHEN s.SettingID IS NULL THEN 0 ELSE 1 END AS IsOverridden,
       d.DataType, d.Category, d.Description,
       CASE WHEN s.SettingID IS NULL THEN d.UpdatedDate ELSE s.UpdatedDate END AS UpdatedDate
FROM EMPLOYEE n
CROSS JOIN (SELECT * FROM SETTINGS WHERE EmployeeID IS NULL) d
LEFT JOIN SETTINGS s ON s.EmployeeID = n.EmployeeID AND s.SettingKey = d.SettingKey;
GO

/* ====================== STORED PROCEDURES ====================== */

-- Search customers by keyword (name / email / phone) and owning employee; a NULL parameter is ignored
-- @ActiveOnly = 1 (default): active customers only; 0: include deactivated ones
-- @SortBy is Name (default) / CreatedDate; anything else falls back to Name.
--     TotalRows carries the number of matching rows before paging - the pager needs it.
CREATE OR ALTER PROCEDURE dbo.sp_SearchCustomer
    @Keyword       NVARCHAR(100) = NULL,
    @OwnerEmployeeID INT           = NULL,
    @ActiveOnly  BIT           = 1,
    @PageNumber  INT           = 1,
    @PageSize    INT           = 20,
    @SortBy      NVARCHAR(20)  = N'Name',
    @SortDesc    BIT           = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageNumber IS NULL OR @PageNumber < 1 SET @PageNumber = 1;
    IF @PageSize   IS NULL OR @PageSize   < 1 SET @PageSize   = 20;
    IF @PageSize   > 100                    SET @PageSize   = 100;
    IF @SortBy IS NULL OR @SortBy NOT IN (N'Name', N'CreatedDate') SET @SortBy = N'Name';

    ;WITH Matched AS (
        SELECT k.CustomerID, k.CustomerName, k.Email, k.Phone, k.Address,
               k.CreatedDate, k.OwnerEmployeeID, n.FullName AS OwnerName, k.IsActive,
               (SELECT COUNT(*) FROM FEEDBACK f WHERE f.CustomerID = k.CustomerID
                                                  AND f.FeedbackStatus IN (N'New', N'InProgress')) AS OpenFeedbackCount,
               (SELECT MAX(c.CareDate) FROM CARE c WHERE c.CustomerID = k.CustomerID) AS LastCareDate
        FROM CUSTOMER k
        LEFT JOIN EMPLOYEE n ON n.EmployeeID = k.OwnerEmployeeID
        WHERE (@Keyword IS NULL OR k.CustomerName LIKE N'%' + @Keyword + N'%'
                               OR k.Email LIKE N'%' + @Keyword + N'%'
                               OR k.Phone    LIKE N'%' + @Keyword + N'%')
          AND (@OwnerEmployeeID IS NULL OR k.OwnerEmployeeID = @OwnerEmployeeID)
          AND (@ActiveOnly = 0 OR k.IsActive = 1)
    )
    SELECT CustomerID, CustomerName, Email, Phone, Address, CreatedDate,
           OwnerEmployeeID, OwnerName, IsActive, OpenFeedbackCount, LastCareDate,
           COUNT(*) OVER () AS TotalRows
    FROM Matched
    ORDER BY
        CASE WHEN @SortBy = N'CreatedDate' AND @SortDesc = 0 THEN CreatedDate END ASC,
        CASE WHEN @SortBy = N'CreatedDate' AND @SortDesc = 1 THEN CreatedDate END DESC,
        CASE WHEN @SortBy = N'Name'        AND @SortDesc = 0 THEN CustomerName END ASC,
        CASE WHEN @SortBy = N'Name'        AND @SortDesc = 1 THEN CustomerName END DESC,
        CustomerID
    OFFSET (@PageNumber - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- Soft delete / restore a customer (used instead of DELETE on the web)
CREATE OR ALTER PROCEDURE dbo.sp_SetCustomerStatus
    @CustomerID     INT,
    @IsActive BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM CUSTOMER WHERE CustomerID = @CustomerID)
        THROW 50006, N'Customer not found.', 1;
    UPDATE CUSTOMER SET IsActive = @IsActive WHERE CustomerID = @CustomerID;
END;
GO

-- Assign an employee to handle a feedback item, moving it to "InProgress" and writing the step.
CREATE OR ALTER PROCEDURE dbo.sp_AssignFeedback
    @FeedbackID INT,
    @EmployeeID INT,
    @Note       NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID)
        THROW 50002, N'Feedback not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM EMPLOYEE WHERE EmployeeID = @EmployeeID)
        THROW 50003, N'Employee not found.', 1;
    IF EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID AND FeedbackStatus = N'Closed')
        THROW 50034, N'This feedback is already closed.', 1;

    BEGIN TRANSACTION;

    UPDATE FEEDBACK
    SET EmployeeID = @EmployeeID,
        FeedbackStatus = CASE WHEN FeedbackStatus = N'New' THEN N'InProgress' ELSE FeedbackStatus END,
        FirstResponseTime = ISNULL(FirstResponseTime, SYSDATETIME())
    WHERE FeedbackID = @FeedbackID;

    INSERT INTO FEEDBACK_HISTORY (FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID,
                                  ChangedByEmployeeID, Note)
    SELECT FeedbackID, N'Assign', FeedbackStatus, FeedbackStatus, NULL, @EmployeeID,
           TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT), ISNULL(@Note, N'Assigned to employee ' + CAST(@EmployeeID AS NVARCHAR(10)))
    FROM FEEDBACK WHERE FeedbackID = @FeedbackID;

    COMMIT TRANSACTION;
END;
GO

-- Add one step to the complaint-resolution timeline (Investigate / Respond / Escalate / Note...)
-- @CauseCategory and @Resolution are optional - the step that identifies the cause or the fix fills them.
CREATE OR ALTER PROCEDURE dbo.sp_AddFeedbackStep
    @FeedbackID     INT,
    @EmployeeID     INT,
    @Step           NVARCHAR(30),
    @Note           NVARCHAR(1000) = NULL,
    @CauseCategory  NVARCHAR(30)   = NULL,
    @Resolution     NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Step NOT IN (N'Assign', N'Investigate', N'Respond', N'Escalate', N'Resolve', N'Close', N'Note')
        THROW 50035, N'Invalid feedback step.', 1;
    IF NOT EXISTS (SELECT 1 FROM EMPLOYEE WHERE EmployeeID = @EmployeeID)
        THROW 50003, N'Employee not found.', 1;
    IF NOT EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID)
        THROW 50002, N'Feedback not found.', 1;
    IF @CauseCategory IS NOT NULL AND @CauseCategory NOT IN (N'Food', N'Service', N'Space', N'Price', N'Other')
        THROW 50035, N'Invalid cause category.', 1;

    DECLARE @status NVARCHAR(50);
    SELECT @status = FeedbackStatus FROM FEEDBACK WHERE FeedbackID = @FeedbackID;
    IF @status = N'Closed' THROW 50034, N'This feedback is already closed.', 1;

    INSERT INTO FEEDBACK_HISTORY (FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID,
                                  ChangedByEmployeeID, Note)
    SELECT FeedbackID, @Step, FeedbackStatus, FeedbackStatus, EmployeeID, EmployeeID, @EmployeeID, @Note
    FROM FEEDBACK WHERE FeedbackID = @FeedbackID;

    UPDATE FEEDBACK
    SET CauseCategory = ISNULL(@CauseCategory, CauseCategory),
        Resolution    = ISNULL(@Resolution, Resolution),
        EmployeeID    = ISNULL(EmployeeID, @EmployeeID),
        FeedbackStatus = CASE WHEN FeedbackStatus = N'New' THEN N'InProgress' ELSE FeedbackStatus END,
        FirstResponseTime = ISNULL(FirstResponseTime, SYSDATETIME()),
        EscalatedTime = CASE WHEN @Step = N'Escalate' AND EscalatedTime IS NULL THEN SYSDATETIME() ELSE EscalatedTime END,
        Priority      = CASE WHEN @Step = N'Escalate' THEN 1 ELSE Priority END
    WHERE FeedbackID = @FeedbackID;
END;
GO

-- Close a complaint: record the cause + resolution, mark that the customer was answered, then Resolved.
CREATE OR ALTER PROCEDURE dbo.sp_ResolveFeedback
    @FeedbackID          INT,
    @EmployeeID          INT,
    @CauseCategory       NVARCHAR(30),
    @Resolution          NVARCHAR(1000),
    @RespondedToCustomer BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID)
        THROW 50002, N'Feedback not found.', 1;
    IF @CauseCategory NOT IN (N'Food', N'Service', N'Space', N'Price', N'Other')
        THROW 50035, N'Invalid cause category.', 1;
    IF @Resolution IS NULL OR LTRIM(RTRIM(@Resolution)) = N''
        THROW 50035, N'A resolution is required before closing a complaint.', 1;
    IF EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID AND FeedbackStatus IN (N'Resolved', N'Closed'))
        THROW 50034, N'This feedback is already resolved.', 1;
    IF EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID AND EmployeeID IS NULL)
        THROW 50004, N'Assign the feedback to an employee before resolving it.', 1;

    BEGIN TRANSACTION;

    UPDATE FEEDBACK
    SET CauseCategory = @CauseCategory,
        Resolution = LEFT(@Resolution, 1000),
        RespondedToCustomer = @RespondedToCustomer,
        FeedbackStatus = N'Resolved'
    WHERE FeedbackID = @FeedbackID;

    INSERT INTO FEEDBACK_HISTORY (FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID,
                                  ChangedByEmployeeID, Note)
    SELECT FeedbackID, N'Resolve', N'InProgress', N'Resolved', EmployeeID, EmployeeID, @EmployeeID,
           LEFT(@Resolution, 1000)
    FROM FEEDBACK WHERE FeedbackID = @FeedbackID;

    COMMIT TRANSACTION;
END;
GO

-- Change the feedback status (ResolvedDate is filled/cleared by a trigger)
CREATE OR ALTER PROCEDURE dbo.sp_UpdateFeedbackStatus
    @FeedbackID      INT,
    @Status NVARCHAR(50),
    @Note    NVARCHAR(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @Status NOT IN (N'New', N'InProgress', N'Resolved', N'Closed')
        THROW 50012, N'Invalid feedback status.', 1;
    IF NOT EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID)
        THROW 50002, N'Feedback not found.', 1;
    IF @Status <> N'New'
       AND EXISTS (SELECT 1 FROM FEEDBACK WHERE FeedbackID = @FeedbackID AND EmployeeID IS NULL)
        THROW 50004, N'Feedback must be assigned to an employee before moving to a processing status.', 1;

    DECLARE @old NVARCHAR(50);
    SELECT @old = FeedbackStatus FROM FEEDBACK WHERE FeedbackID = @FeedbackID;

    INSERT INTO FEEDBACK_HISTORY (FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID,
                                  ChangedByEmployeeID, Note)
    SELECT FeedbackID,
           CASE WHEN @Status = N'Closed' THEN N'Close'
                WHEN @Status = N'Resolved' THEN N'Resolve' ELSE NULL END,
           @old, @Status, EmployeeID, EmployeeID,
           TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT), @Note
    FROM FEEDBACK WHERE FeedbackID = @FeedbackID;

    UPDATE FEEDBACK
    SET FeedbackStatus = @Status,
        Note = ISNULL(@Note, Note)
    WHERE FeedbackID = @FeedbackID;
END;
GO

-- Chatbot: answer from the FAQ catalogue, otherwise point the customer to a support employee.
-- Returns ONE row: Matched, FaqID, Answer, StaffName, StaffPhone, StaffEmail, DepartmentName.
-- A question that cannot be answered is written to FAQ_UNANSWERED so a manager can add a FAQ entry.
CREATE OR ALTER PROCEDURE dbo.sp_AskChatbot
    @Question          NVARCHAR(500),
    @CustomerAccountID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @q NVARCHAR(520) = N'%' + LTRIM(RTRIM(ISNULL(@Question, N''))) + N'%';
    DECLARE @faqID INT, @score INT;

    -- Best match = the FAQ with the most keywords found in the question
    ;WITH Hit AS (
        SELECT f.FaqID,
               CASE WHEN f.Question LIKE @q THEN 1 ELSE 0 END
             + (SELECT COUNT(*) FROM STRING_SPLIT(ISNULL(f.Keywords, N''), N',') k
                WHERE LTRIM(RTRIM(k.value)) <> N'' AND @Question LIKE N'%' + LTRIM(RTRIM(k.value)) + N'%') AS Score
        FROM FAQ f
        WHERE f.IsActive = 1
    )
    SELECT TOP (1) @faqID = FaqID, @score = Score
    FROM Hit
    WHERE Score > 0
    ORDER BY Score DESC, FaqID;

    IF @faqID IS NOT NULL
    BEGIN
        UPDATE FAQ SET ViewCount = ViewCount + 1 WHERE FaqID = @faqID;

        SELECT CAST(1 AS BIT) AS Matched, f.FaqID, f.Answer,
               CAST(NULL AS NVARCHAR(100)) AS StaffName, CAST(NULL AS NVARCHAR(15)) AS StaffPhone,
               CAST(NULL AS NVARCHAR(100)) AS StaffEmail, CAST(NULL AS NVARCHAR(100)) AS DepartmentName
        FROM FAQ f WHERE f.FaqID = @faqID;
        RETURN;
    END

    -- No answer: log it and pick the employee the customer should contact
    INSERT INTO FAQ_UNANSWERED (Question, CustomerAccountID)
    VALUES (LEFT(ISNULL(@Question, N''), 500), @CustomerAccountID);

    ;WITH Staff AS (
        SELECT n.EmployeeID, n.FullName, n.Phone, n.Email, pb.DepartmentName,
               ROW_NUMBER() OVER (
                   ORDER BY CASE WHEN pb.DepartmentName LIKE N'%Chăm sóc%' THEN 0 ELSE 1 END,
                            CASE WHEN a.Role = N'Support' THEN 0 ELSE 1 END,
                            n.EmployeeID) AS rn
        FROM EMPLOYEE n
        JOIN DEPARTMENT pb ON pb.DepartmentID = n.DepartmentID
        LEFT JOIN ACCOUNT a ON a.EmployeeID = n.EmployeeID AND a.IsActive = 1
        WHERE n.Position = N'Staff'
    )
    SELECT CAST(0 AS BIT) AS Matched, CAST(NULL AS INT) AS FaqID,
           N'Câu hỏi này cần nhân viên tư vấn trực tiếp để trả lời chính xác.' AS Answer,
           s.FullName AS StaffName, s.Phone AS StaffPhone, s.Email AS StaffEmail, s.DepartmentName
    FROM Staff s WHERE s.rn = 1;
END;
GO

-- Manager approves or rejects a self-registered customer account
CREATE OR ALTER PROCEDURE dbo.sp_ApproveCustomerAccount
    @CustomerAccountID INT,
    @EmployeeID        INT,
    @Approve           BIT,
    @Reason            NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM CUSTOMER_ACCOUNT WHERE CustomerAccountID = @CustomerAccountID)
        THROW 50022, N'Customer account not found.', 1;

    UPDATE CUSTOMER_ACCOUNT
    SET IsApproved = @Approve,
        ApprovedByEmployeeID = @EmployeeID,
        ApprovedDate = SYSDATETIME(),
        RejectReason = CASE WHEN @Approve = 1 THEN NULL ELSE LEFT(@Reason, 300) END
    WHERE CustomerAccountID = @CustomerAccountID;
END;
GO

-- Lock or unlock a customer portal account
CREATE OR ALTER PROCEDURE dbo.sp_SetCustomerAccountStatus
    @CustomerAccountID INT,
    @IsActive          BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM CUSTOMER_ACCOUNT WHERE CustomerAccountID = @CustomerAccountID)
        THROW 50022, N'Customer account not found.', 1;
    UPDATE CUSTOMER_ACCOUNT SET IsActive = @IsActive WHERE CustomerAccountID = @CustomerAccountID;
END;
GO

/* ====================== TRIGGERS ====================== */

-- 1. Care record: a satisfaction score is allowed only for a care type that requires a survey
CREATE OR ALTER TRIGGER dbo.trg_Care_ValidateSatisfaction
ON CARE
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN CARE_TYPE t ON t.TypeName = i.CareType
        WHERE i.SatisfactionScore IS NOT NULL AND t.RequiresSurvey = 0)
        THROW 50025, N'A satisfaction score is only allowed for a care type that requires a survey.', 1;
END;
GO

-- 2. Feedback: fill ResolvedDate when "Resolved"/"Closed"; clear it when reopened
--    (the assignee requirement lives in the CHECK constraint CHK_Feedback_Assignee)
CREATE OR ALTER TRIGGER dbo.trg_Feedback_FillResolvedDate
ON FEEDBACK
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE p
    SET ResolvedDate = CASE WHEN i.FeedbackStatus IN (N'Resolved', N'Closed')
                        THEN CAST(GETDATE() AS DATE) ELSE NULL END
    FROM FEEDBACK p
    JOIN inserted i ON i.FeedbackID = p.FeedbackID
    WHERE (i.FeedbackStatus IN (N'Resolved', N'Closed') AND p.ResolvedDate IS NULL)
       OR (i.FeedbackStatus NOT IN (N'Resolved', N'Closed') AND p.ResolvedDate IS NOT NULL);
END;
GO

-- 3. Feedback audit log: status change or assignee change
CREATE OR ALTER TRIGGER dbo.trg_Feedback_AuditLog
ON FEEDBACK
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actorID INT = TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'FEEDBACK', i.FeedbackID,
           CASE WHEN ISNULL(i.EmployeeID, 0) <> ISNULL(d.EmployeeID, 0) THEN N'Assign' ELSE N'StatusChange' END,
           d.FeedbackStatus + N' -> ' + i.FeedbackStatus
             + N' | Assignee: ' + ISNULL(CAST(d.EmployeeID AS NVARCHAR(10)), N'none')
             + N' -> ' + ISNULL(CAST(i.EmployeeID AS NVARCHAR(10)), N'none')
    FROM inserted i
    JOIN deleted d ON d.FeedbackID = i.FeedbackID
    WHERE i.FeedbackStatus <> d.FeedbackStatus OR ISNULL(i.EmployeeID, 0) <> ISNULL(d.EmployeeID, 0);
END;
GO

-- 4. Reject deleting a customer that still has feedback; otherwise delete the related care data too
--    (the web app should use sp_SetCustomerStatus for a soft delete instead of DELETE)
CREATE OR ALTER TRIGGER dbo.trg_Customer_PreventDelete
ON CUSTOMER
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM FEEDBACK h JOIN deleted d ON d.CustomerID = h.CustomerID)
        THROW 50005, N'Cannot delete a customer that still has feedback. Use sp_SetCustomerStatus to deactivate instead.', 1;

    DELETE FROM CARE     WHERE CustomerID IN (SELECT CustomerID FROM deleted);
    DELETE FROM CONTACT  WHERE CustomerID IN (SELECT CustomerID FROM deleted);
    DELETE FROM CUSTOMER_ACCOUNT WHERE CustomerID IN (SELECT CustomerID FROM deleted);
    DELETE FROM CUSTOMER WHERE CustomerID IN (SELECT CustomerID FROM deleted);
END;
GO

-- 5. Employee audit log: insert / change / delete.
CREATE OR ALTER TRIGGER dbo.trg_Employee_AuditLog
ON EMPLOYEE
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actorID INT = TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'EMPLOYEE', i.EmployeeID, N'Insert',
           LEFT(N'Department ' + CAST(i.DepartmentID AS NVARCHAR(10)) + N' | ' + i.Position, 500)
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.EmployeeID = i.EmployeeID);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'EMPLOYEE', i.EmployeeID, N'Update',
           LEFT(
               CASE WHEN i.FullName <> d.FullName
                    THEN N'Name: ' + d.FullName + N' -> ' + i.FullName + N' | ' ELSE N'' END
             + CASE WHEN i.DepartmentID <> d.DepartmentID
                    THEN N'Department: ' + CAST(d.DepartmentID AS NVARCHAR(10)) + N' -> '
                         + CAST(i.DepartmentID AS NVARCHAR(10)) + N' | ' ELSE N'' END
             + CASE WHEN i.Position <> d.Position
                    THEN N'Position: ' + d.Position + N' -> ' + i.Position + N' | ' ELSE N'' END
             + CASE WHEN i.Email <> d.Email THEN N'Email changed | ' ELSE N'' END
             + CASE WHEN i.Phone <> d.Phone THEN N'Phone changed | ' ELSE N'' END
             + CASE WHEN i.Gender <> d.Gender
                    THEN N'Gender: ' + d.Gender + N' -> ' + i.Gender ELSE N'' END, 500)
    FROM inserted i
    JOIN deleted d ON d.EmployeeID = i.EmployeeID
    WHERE i.FullName <> d.FullName
       OR i.DepartmentID <> d.DepartmentID
       OR i.Position <> d.Position
       OR i.Email <> d.Email
       OR i.Phone <> d.Phone
       OR i.Gender <> d.Gender;

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'EMPLOYEE', d.EmployeeID, N'Delete',
           LEFT(d.FullName + N' | ' + d.Email, 500)
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.EmployeeID = d.EmployeeID);
END;
GO

-- 6. Account audit log: create / role or lock change / delete.
--    The password hash is NEVER written to the log.
CREATE OR ALTER TRIGGER dbo.trg_Account_AuditLog
ON ACCOUNT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actorID INT = TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'ACCOUNT', i.AccountID, N'Insert',
           LEFT(N'Username ' + i.Username + N' | ' + i.Role + N' | '
                + CASE WHEN i.IsActive = 1 THEN N'Active' ELSE N'Locked' END, 500)
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.AccountID = i.AccountID);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'ACCOUNT', i.AccountID, N'Update',
           LEFT(
               CASE WHEN i.Username <> d.Username
                    THEN N'Username: ' + d.Username + N' -> ' + i.Username + N' | ' ELSE N'' END
             + CASE WHEN i.Role <> d.Role
                    THEN N'Role: ' + d.Role + N' -> ' + i.Role + N' | ' ELSE N'' END
             + CASE WHEN i.IsActive <> d.IsActive
                    THEN N'State: ' + CASE WHEN d.IsActive = 1 THEN N'Active' ELSE N'Locked' END
                         + N' -> ' + CASE WHEN i.IsActive = 1 THEN N'Active' ELSE N'Locked' END
                    ELSE N'' END, 500)
    FROM inserted i
    JOIN deleted d ON d.AccountID = i.AccountID
    WHERE i.Username <> d.Username
       OR i.Role <> d.Role
       OR i.IsActive <> d.IsActive;

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'ACCOUNT', d.AccountID, N'Delete', LEFT(N'Username ' + d.Username, 500)
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.AccountID = d.AccountID);
END;
GO

/* ====================== ROLES ====================== */
-- The real authorization lives at the web layer via ACCOUNT.Role; the roles below are for demoing
-- DB-level authorization or for the case where each role has its own login.
CREATE ROLE role_Manager;
CREATE ROLE role_Sales;
CREATE ROLE role_Support;
GO

GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE ON SCHEMA::dbo TO role_Manager;

-- Sales: manage customers; read contacts/care; write contacts
GRANT SELECT, INSERT, UPDATE ON CUSTOMER  TO role_Sales;
GRANT SELECT, INSERT         ON CONTACT   TO role_Sales;
GRANT SELECT                 ON CARE      TO role_Sales;
GRANT SELECT                 ON EMPLOYEE  TO role_Sales;
GRANT SELECT                 ON DEPARTMENT TO role_Sales;
GRANT SELECT                 ON vw_CustomerOverview TO role_Sales;
GRANT SELECT                 ON vw_OpenFeedback TO role_Sales;
GRANT EXECUTE ON sp_SearchCustomer    TO role_Sales;
GRANT EXECUTE ON sp_SetCustomerStatus TO role_Sales;
GRANT EXECUTE ON sp_AssignFeedback    TO role_Sales;
GRANT EXECUTE ON sp_AddFeedbackStep   TO role_Sales;
GRANT EXECUTE ON sp_ResolveFeedback   TO role_Sales;
GRANT EXECUTE ON sp_UpdateFeedbackStatus TO role_Sales;
GRANT SELECT ON CARE_TYPE TO role_Sales;
GRANT SELECT ON FAQ TO role_Sales;
GRANT EXECUTE ON sp_AskChatbot TO role_Sales;

-- Support: write contacts, care, feedback; read-only customers
GRANT SELECT ON CUSTOMER TO role_Support;
GRANT SELECT ON EMPLOYEE TO role_Support;
GRANT SELECT ON DEPARTMENT TO role_Support;
GRANT SELECT, INSERT, UPDATE ON CONTACT  TO role_Support;
GRANT SELECT, INSERT, UPDATE ON CARE     TO role_Support;
GRANT SELECT, INSERT, UPDATE ON FEEDBACK TO role_Support;
GRANT SELECT, INSERT         ON FEEDBACK_HISTORY TO role_Support;
GRANT SELECT ON vw_OpenFeedback       TO role_Support;
GRANT SELECT ON vw_CustomerOverview   TO role_Support;
GRANT EXECUTE ON sp_SearchCustomer        TO role_Support;
GRANT EXECUTE ON sp_AssignFeedback        TO role_Support;
GRANT EXECUTE ON sp_AddFeedbackStep       TO role_Support;
GRANT EXECUTE ON sp_ResolveFeedback       TO role_Support;
GRANT EXECUTE ON sp_UpdateFeedbackStatus   TO role_Support;
GRANT SELECT ON CARE_TYPE TO role_Support;
GRANT SELECT ON FAQ TO role_Support;
GRANT EXECUTE ON sp_AskChatbot TO role_Support;
-- ACCOUNT and AUDIT_LOG are not granted to Sales / Support (Manager only)
GO

/* ====================== QUICK TEST (run after loading 03_SampleData.sql) ======================
EXEC sp_set_session_context N'EmployeeID', 5;      -- pretend a support employee is logged in

EXEC sp_SearchCustomer @Keyword = N'An', @PageNumber = 1, @PageSize = 10;
EXEC sp_AssignFeedback @FeedbackID = 1, @EmployeeID = 5;                        -- New -> InProgress
EXEC sp_AddFeedbackStep @FeedbackID = 1, @EmployeeID = 5, @Step = N'Investigate',
     @CauseCategory = N'Food', @Note = N'Món lên chậm vì bếp quá tải';
EXEC sp_ResolveFeedback @FeedbackID = 1, @EmployeeID = 5, @CauseCategory = N'Food',
     @Resolution = N'Xin lỗi khách, tặng voucher lần sau';
SELECT * FROM FEEDBACK_HISTORY WHERE FeedbackID = 1 ORDER BY ChangedTime;
EXEC sp_AskChatbot @Question = N'quán mở cửa lúc mấy giờ';
EXEC sp_AskChatbot @Question = N'khiếu nại của tôi xử lý đến đâu rồi';
SELECT * FROM FAQ_UNANSWERED ORDER BY AskedTime DESC;
===================================================================== */
