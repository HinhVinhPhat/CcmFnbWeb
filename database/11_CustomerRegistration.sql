/* =====================================================================
   File 11/11: CUSTOMER PORTAL SELF-REGISTRATION (M19)
   RUN ORDER: 01 -> 02 -> 03 -> 04 -> 05 -> 06 -> 07 -> 08 -> 09 -> 10 -> 11

   Until now CUSTOMER_ACCOUNT only came from the sample data. This file adds
   the one procedure that turns a public registration form into a customer
   plus a portal account waiting for a Manager to approve it, the list view the
   administration screen reads, and the approval / audit rules that go with it:
     - sp_RegisterCustomerAccount : CUSTOMER + CUSTOMER_ACCOUNT in one transaction
     - vw_CustomerAccountList     : the account list with its derived status
     - sp_ApproveCustomerAccount  : re-created, a rejection now needs a reason
     - trg_CustomerAccount_AuditLog : Insert / Approve / Reject / Lock / Unlock

   Error codes added by this file:
     50043 Invalid registration data

   Requires files 01 and 02 (CUSTOMER, CUSTOMER_ACCOUNT, AUDIT_LOG, the roles).
   Safe to run again: it only re-creates a view, two procedures and a trigger.
   Re-running file 02 puts the old sp_ApproveCustomerAccount back, so run this
   file again after it.
   ===================================================================== */
USE CcmFnbDB;
GO
SET NOCOUNT ON;
GO

/* ====================== 1. ACCOUNT LIST ====================== */

-- One row per portal account with the status the screens show. The status is derived, never stored:
--   Locked   - a Manager locked the account (wins over everything else)
--   Approved - the Manager approved it
--   Rejected - not approved and the Manager left a reason
--   Pending  - not approved yet, nobody has answered
-- StatusSort puts the accounts waiting for an answer first when the list is sorted by it.
CREATE OR ALTER VIEW dbo.vw_CustomerAccountList
AS
SELECT a.CustomerAccountID,
       a.CustomerID,
       c.CustomerName,
       c.Email  AS CustomerEmail,
       c.Phone  AS CustomerPhone,
       a.Username,
       a.Email,
       a.IsApproved,
       a.IsActive,
       a.CreatedDate,
       a.ApprovedByEmployeeID,
       e.FullName AS ApprovedByName,
       a.ApprovedDate,
       a.RejectReason,
       a.LastLoginTime,
       CASE WHEN a.IsActive = 0                 THEN N'Locked'
            WHEN a.IsApproved = 1               THEN N'Approved'
            WHEN a.RejectReason IS NOT NULL     THEN N'Rejected'
            ELSE N'Pending' END AS Status,
       CASE WHEN a.IsActive = 0                 THEN 4
            WHEN a.IsApproved = 1               THEN 2
            WHEN a.RejectReason IS NOT NULL     THEN 3
            ELSE 1 END AS StatusSort
FROM CUSTOMER_ACCOUNT a
JOIN CUSTOMER c       ON c.CustomerID = a.CustomerID
LEFT JOIN EMPLOYEE e  ON e.EmployeeID = a.ApprovedByEmployeeID;
GO

/* ====================== 2. SELF-REGISTRATION ====================== */

-- Creates a brand-new customer and a portal account that still needs approval. The email may not
-- belong to a customer of the company (50031) and neither the username nor the email may already
-- have an account (50030). The web application hashes the password with PasswordHasher before it
-- calls this procedure; a plain-text password never reaches the database.
CREATE OR ALTER PROCEDURE dbo.sp_RegisterCustomerAccount
    @FullName         NVARCHAR(100),
    @Email            NVARCHAR(100),
    @Phone            NVARCHAR(15)  = NULL,
    @Username         NVARCHAR(50),
    @PasswordHash     VARCHAR(255),
    @CustomerAccountID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @FullName = NULLIF(LTRIM(RTRIM(@FullName)), N'');
    SET @Email    = LOWER(NULLIF(LTRIM(RTRIM(@Email)), N''));
    SET @Phone    = NULLIF(LTRIM(RTRIM(@Phone)), N'');
    SET @Username = NULLIF(LTRIM(RTRIM(@Username)), N'');

    -- Shape of the input. The CHECK constraints say the same thing; checking here first gives the
    -- registration screen one business message instead of a raw constraint name.
    IF @FullName IS NULL OR @Email IS NULL OR @Username IS NULL
       OR @PasswordHash IS NULL OR LEN(@PasswordHash) = 0
       OR LEN(@FullName) > 100 OR LEN(@Email) > 100 OR LEN(@Username) > 50
       OR @Email NOT LIKE N'_%@_%._%'
       OR @Username LIKE N'%[^A-Za-z0-9._-]%'
       OR (@Phone IS NOT NULL AND (@Phone LIKE N'%[^0-9]%' OR LEN(@Phone) NOT BETWEEN 9 AND 11))
        THROW 50043, N'Invalid registration data.', 1;

    -- The account is unique by username and by email; the customer is unique by email.
    IF EXISTS (SELECT 1 FROM CUSTOMER_ACCOUNT WHERE Username = @Username OR Email = @Email)
        THROW 50030, N'Customer account already exists.', 1;

    IF EXISTS (SELECT 1 FROM CUSTOMER WHERE Email = @Email)
        THROW 50031, N'Email already belongs to a customer.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO CUSTOMER (CustomerName, Email, Phone, Source, CreatedDate,
                              OwnerEmployeeID, IsActive)
        VALUES (@FullName, @Email, @Phone, N'Website', CAST(GETDATE() AS DATE),
                NULL, 1);

        DECLARE @CustomerID INT = SCOPE_IDENTITY();

        INSERT INTO CUSTOMER_ACCOUNT (CustomerID, Username, PasswordHash, Email, IsApproved, IsActive)
        VALUES (@CustomerID, @Username, @PasswordHash, @Email, 0, 1);

        SET @CustomerAccountID = SCOPE_IDENTITY();

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ====================== 3. APPROVAL RULE ====================== */

-- Manager approves or rejects a self-registered account. Re-created from file 02: a rejection now
-- needs a reason, and approving clears the reason of an earlier rejection.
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

    IF NOT EXISTS (SELECT 1 FROM EMPLOYEE WHERE EmployeeID = @EmployeeID)
        THROW 50003, N'Employee not found.', 1;

    SET @Reason = NULLIF(LTRIM(RTRIM(@Reason)), N'');

    IF @Approve = 0 AND @Reason IS NULL
        THROW 50017, N'A reason is required when rejecting.', 1;

    UPDATE CUSTOMER_ACCOUNT
    SET IsApproved = @Approve,
        ApprovedByEmployeeID = @EmployeeID,
        ApprovedDate = SYSDATETIME(),
        RejectReason = CASE WHEN @Approve = 1 THEN NULL ELSE LEFT(@Reason, 300) END
    WHERE CustomerAccountID = @CustomerAccountID;
END;
GO

/* ====================== 4. AUDIT LOG ====================== */

-- The portal account audit trail. The actor comes from SESSION_CONTEXT, which the web application
-- fills for every connection; a self-registration has no employee behind it, so EmployeeID is NULL
-- and the audit screen shows "System".
CREATE OR ALTER TRIGGER dbo.trg_CustomerAccount_AuditLog
ON dbo.CUSTOMER_ACCOUNT
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @actorID INT = TRY_CAST(SESSION_CONTEXT(N'EmployeeID') AS INT);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'CUSTOMER_ACCOUNT', i.CustomerAccountID, N'Insert',
           LEFT(N'Registration: ' + i.Username
                + CASE WHEN i.IsApproved = 1 THEN N' | Approved' ELSE N' | Pending' END, 500)
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.CustomerAccountID = i.CustomerAccountID);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'CUSTOMER_ACCOUNT', i.CustomerAccountID,
           CASE WHEN i.IsApproved = 1 THEN N'Approve' ELSE N'Reject' END,
           LEFT(CASE WHEN i.IsApproved = 1 THEN N'Approved'
                     ELSE N'Rejected: ' + ISNULL(i.RejectReason, N'') END, 500)
    FROM inserted i
    JOIN deleted d ON d.CustomerAccountID = i.CustomerAccountID
    WHERE i.IsApproved <> d.IsApproved
       OR (i.RejectReason IS NOT NULL AND ISNULL(d.RejectReason, N'') <> i.RejectReason);

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'CUSTOMER_ACCOUNT', i.CustomerAccountID,
           CASE WHEN i.IsActive = 1 THEN N'Unlock' ELSE N'Lock' END,
           CASE WHEN i.IsActive = 1 THEN N'Unlocked' ELSE N'Locked' END
    FROM inserted i
    JOIN deleted d ON d.CustomerAccountID = i.CustomerAccountID
    WHERE i.IsActive <> d.IsActive;

    INSERT INTO AUDIT_LOG (EmployeeID, TableName, RecordID, Action, Detail)
    SELECT @actorID, N'CUSTOMER_ACCOUNT', d.CustomerAccountID, N'Delete',
           LEFT(N'Username: ' + d.Username, 500)
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.CustomerAccountID = d.CustomerAccountID);
END;
GO

/* ====================== 6. DEMO SELF-REGISTRATION ====================== */

-- 03_SampleData.sql already seeds one account waiting for approval (username "olivia"). Nothing is
-- inserted here: running this file again must not create a second registration.
GO
