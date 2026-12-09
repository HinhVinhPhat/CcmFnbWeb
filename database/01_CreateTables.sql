/* =====================================================================
   HE THONG CHAM SOC KHACH HANG  -  QUAN AN PHO XANH
   File 1/5: Create database + tables + indexes
   RUN ORDER: 01_CreateTables -> 02_Function_View_Proc_Trigger -> 03_SampleData
              -> 04_CreateAppUser -> 05_AddressData
              (roi tiep 06 -> 11)
   Pham vi: chi cham soc khach hang nha hang. Khong con hop dong, hoa don,
   thanh toan, san pham, yeu cau dich vu. Khach hang chi la ca nhan.
   Safe to run repeatedly (drops the old database first).
   Note: save this file as UTF-8 with BOM; if you use sqlcmd add -f 65001.
   ===================================================================== */
USE master;
GO
IF DB_ID(N'CcmFnbDB') IS NOT NULL
BEGIN
    ALTER DATABASE CcmFnbDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE CcmFnbDB;
END
GO
CREATE DATABASE CcmFnbDB;
GO
USE CcmFnbDB;
GO

-- 1. DEPARTMENT
CREATE TABLE DEPARTMENT (
    DepartmentID   INT IDENTITY(1,1) PRIMARY KEY,
    DepartmentName  NVARCHAR(100) NOT NULL UNIQUE
);
GO

-- 2. EMPLOYEE
CREATE TABLE EMPLOYEE (
    EmployeeID        INT IDENTITY(1,1) PRIMARY KEY,
    FullName     NVARCHAR(100) NOT NULL,
    Email     NVARCHAR(100) NOT NULL UNIQUE,
    Phone        NVARCHAR(15) NOT NULL UNIQUE,
    Gender    NVARCHAR(10) NOT NULL,
    Position      NVARCHAR(50) NOT NULL,
    DepartmentID  INT NOT NULL,
    CONSTRAINT FK_Employee_Department FOREIGN KEY (DepartmentID) REFERENCES DEPARTMENT(DepartmentID),
    CONSTRAINT CHK_Employee_Gender CHECK (Gender IN (N'Male', N'Female', N'Other')),
    CONSTRAINT CHK_Employee_Position   CHECK (Position IN (N'Manager', N'Staff')),
    CONSTRAINT CHK_Employee_Email    CHECK (Email LIKE N'_%@_%._%'),
    CONSTRAINT CHK_Employee_Phone CHECK (Phone NOT LIKE N'%[^0-9]%' AND LEN(Phone) BETWEEN 9 AND 11)
);
GO

-- 3. ACCOUNT (web login; each employee has at most one account)
CREATE TABLE ACCOUNT (
    AccountID          INT IDENTITY(1,1) PRIMARY KEY,
    Username   NVARCHAR(50) NOT NULL UNIQUE,
    PasswordHash   VARCHAR(255) NOT NULL,       -- only the hash is stored, never the raw password
    Role        NVARCHAR(30) NOT NULL,          -- Manager | Sales | Support
    EmployeeID          INT NOT NULL UNIQUE,
    IsActive      BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Account_Employee FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT CHK_Account_Role CHECK (Role IN (N'Manager', N'Sales', N'Support'))
);
GO

-- 4-5. PROVINCE / WARD (Vietnamese administrative catalogue, two levels since the 2025 reform).
-- DATA is loaded by 05_AddressData.sql, which is generated from database/address/vn-provinces.json.
CREATE TABLE PROVINCE (
    ProvinceCode  INT NOT NULL PRIMARY KEY,          -- official code from provinces.open-api.vn
    ProvinceName  NVARCHAR(100) NOT NULL,
    DivisionType  NVARCHAR(50) NOT NULL,             -- tỉnh | thành phố trung ương
    IsActive      BIT NOT NULL DEFAULT 1             -- 0 = no longer in the source, kept for old addresses
);
GO

CREATE TABLE WARD (
    WardCode      INT NOT NULL PRIMARY KEY,          -- official code from provinces.open-api.vn
    ProvinceCode  INT NOT NULL,
    WardName      NVARCHAR(100) NOT NULL,
    DivisionType  NVARCHAR(50) NOT NULL,             -- phường | xã | đặc khu
    IsActive      BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Ward_Province FOREIGN KEY (ProvinceCode) REFERENCES PROVINCE(ProvinceCode)
);
GO
CREATE INDEX IX_Ward_Province ON WARD(ProvinceCode);
GO

-- 6. CUSTOMER (quán chỉ phục vụ khách cá nhân, không có khách doanh nghiệp)
CREATE TABLE CUSTOMER (
    CustomerID          INT IDENTITY(1,1) PRIMARY KEY,
    CustomerName       NVARCHAR(100) NOT NULL,          -- họ tên khách
    Email       NVARCHAR(100),                   -- conditional unique, see index UX_Customer_Email below
    Phone          NVARCHAR(15),
    Gender      NVARCHAR(10),                    -- Male | Female | Other
    DateOfBirth      DATE,
    Address        NVARCHAR(255),                  -- street detail ("số nhà, tên đường")
    ProvinceCode  INT NULL,                         -- structured address (optional)
    WardCode      INT NULL,
    Source       NVARCHAR(50),                    -- Website | Referral | Event | Facebook | Phone
    CreatedDate       DATE NOT NULL DEFAULT GETDATE(),
    OwnerEmployeeID  INT NULL,                        -- owning employee (powers the "my customers" screen)
    IsActive      BIT NOT NULL DEFAULT 1,          -- soft delete: 0 = no longer cared for
    CONSTRAINT FK_Customer_Owner FOREIGN KEY (OwnerEmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT FK_Customer_Province FOREIGN KEY (ProvinceCode) REFERENCES PROVINCE(ProvinceCode),
    CONSTRAINT FK_Customer_Ward FOREIGN KEY (WardCode) REFERENCES WARD(WardCode),
    CONSTRAINT CHK_Customer_Gender CHECK (Gender IN (N'Male', N'Female', N'Other')),
    CONSTRAINT CHK_Customer_Phone     CHECK (Phone IS NULL OR (Phone NOT LIKE N'%[^0-9]%' AND LEN(Phone) BETWEEN 9 AND 11)),
    CONSTRAINT CHK_Customer_Email    CHECK (Email IS NULL OR Email LIKE N'_%@_%._%'),
    CONSTRAINT CHK_Customer_DateOfBirth CHECK (DateOfBirth IS NULL OR DateOfBirth < CreatedDate),
    CONSTRAINT CHK_Customer_Contact  CHECK (Email IS NOT NULL OR Phone IS NOT NULL)   -- must have at least one contact method
);
GO

-- 6b. CUSTOMER PORTAL ACCOUNT (self-registration, approved by a Manager; never part of ACCOUNT)
CREATE TABLE CUSTOMER_ACCOUNT (
    CustomerAccountID     INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID            INT NOT NULL UNIQUE,          -- one portal account per customer
    Username              NVARCHAR(50) NOT NULL UNIQUE,
    PasswordHash          VARCHAR(255) NOT NULL,        -- PasswordHasher, never plain text
    Email                 NVARCHAR(100) NOT NULL UNIQUE, -- blocks a second registration with the same email
    IsApproved            BIT NOT NULL DEFAULT 0,
    IsActive              BIT NOT NULL DEFAULT 1,
    CreatedDate           DATETIME NOT NULL DEFAULT SYSDATETIME(),
    ApprovedByEmployeeID  INT NULL,
    ApprovedDate          DATETIME NULL,
    RejectReason          NVARCHAR(300) NULL,
    LastLoginTime         DATETIME NULL,
    CONSTRAINT FK_CustomerAccount_Customer FOREIGN KEY (CustomerID) REFERENCES CUSTOMER(CustomerID),
    CONSTRAINT FK_CustomerAccount_Employee FOREIGN KEY (ApprovedByEmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT CHK_CustomerAccount_Email CHECK (Email LIKE N'_%@_%._%')
);
GO

-- 7b. CUSTOMER CARE TYPE (the restaurant configures its own care types; no hard-coded CHECK)
CREATE TABLE CARE_TYPE (
    CareTypeID     INT IDENTITY(1,1) PRIMARY KEY,
    TypeName       NVARCHAR(80) NOT NULL UNIQUE,     -- CARE.CareType stores this name (snapshot)
    RequiresSurvey BIT NOT NULL DEFAULT 0,           -- only these types may carry SatisfactionScore
    IsActive       BIT NOT NULL DEFAULT 1,
    SortOrder      INT NOT NULL DEFAULT 0
);
GO

-- 10. CONTACT HISTORY
CREATE TABLE CONTACT (
    ContactID        INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID        INT NOT NULL,
    EmployeeID        INT NOT NULL,
    ContactTime  DATETIME NOT NULL DEFAULT GETDATE(),
    Channel    NVARCHAR(50) NOT NULL,
    Content   NVARCHAR(1000),
    Result    NVARCHAR(200),
    CONSTRAINT FK_Contact_Customer FOREIGN KEY (CustomerID) REFERENCES CUSTOMER(CustomerID),
    CONSTRAINT FK_Contact_Employee  FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT CHK_Contact_Channel CHECK (Channel IN (N'Phone', N'Email', N'Zalo', N'InPerson', N'Other'))
);
GO

-- 11. CUSTOMER CARE
CREATE TABLE CARE (
    CareID         INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID         INT NOT NULL,
    EmployeeID         INT NOT NULL,
    CareDate       DATE NOT NULL DEFAULT GETDATE(),
    CareType       NVARCHAR(80) NOT NULL,
    Content    NVARCHAR(1000),
    Result     NVARCHAR(200),
    SatisfactionScore  TINYINT NULL,                 -- 1-5, only for the "Survey" type
    NextAppointmentDate  DATE,
    CONSTRAINT FK_Care_Customer FOREIGN KEY (CustomerID) REFERENCES CUSTOMER(CustomerID),
    CONSTRAINT FK_Care_Employee  FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT FK_Care_Type FOREIGN KEY (CareType) REFERENCES CARE_TYPE(TypeName) ON UPDATE CASCADE,
    CONSTRAINT CHK_Care_SatisfactionScore  CHECK (SatisfactionScore IS NULL OR SatisfactionScore BETWEEN 1 AND 5),
    CONSTRAINT CHK_Care_NextAppointment   CHECK (NextAppointmentDate IS NULL OR NextAppointmentDate >= CareDate)
);
GO

-- 13. FEEDBACK / COMPLAINT (một bản ghi = một ý kiến hoặc một khiếu nại của khách)
CREATE TABLE FEEDBACK (
    FeedbackID         INT IDENTITY(1,1) PRIMARY KEY,
    CustomerID         INT NOT NULL,
    EmployeeID         INT NULL,                     -- NULL = not assigned yet
    CreatedTime   DATETIME NOT NULL DEFAULT GETDATE(),
    FeedbackType       NVARCHAR(50) NOT NULL,
    Content    NVARCHAR(2000),
    Priority  TINYINT NOT NULL DEFAULT 2,   -- 1: High | 2: Medium | 3: Low
    FeedbackStatus  NVARCHAR(50) NOT NULL DEFAULT N'New',
    DueDate      DATE NULL,
    ResolvedDate     DATE NULL,                    -- trigger fills this when "Resolved"/"Closed"
    Note       NVARCHAR(500),
    -- Quy trinh giai quyet khieu nai (xem FEEDBACK_ACTION de biet lich su tung buoc)
    CauseCategory  NVARCHAR(30) NULL,           -- Food | Service | Space | Price | Other
    Resolution     NVARCHAR(1000) NULL,         -- hướng giải quyết đã chọn
    RespondedToCustomer BIT NOT NULL DEFAULT 0, -- đã phản hồi khách chưa
    EscalatedTime  DATETIME NULL,               -- thời điểm leo thang lên quản lý
    FirstResponseTime DATETIME NULL,            -- thời điểm nhân viên tiếp nhận lần đầu (SLA)
    CONSTRAINT FK_Feedback_Customer FOREIGN KEY (CustomerID) REFERENCES CUSTOMER(CustomerID),
    CONSTRAINT FK_Feedback_Employee  FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT CHK_Feedback_Type      CHECK (FeedbackType IN (N'Complaint', N'Suggestion', N'GeneralFeedback', N'Compliment')),
    CONSTRAINT CHK_Feedback_Priority    CHECK (Priority IN (1, 2, 3)),
    CONSTRAINT CHK_Feedback_Status CHECK (FeedbackStatus IN (N'New', N'InProgress', N'Resolved', N'Closed')),
    CONSTRAINT CHK_Feedback_Cause CHECK (CauseCategory IS NULL OR CauseCategory IN (N'Food', N'Service', N'Space', N'Price', N'Other')),
    CONSTRAINT CHK_Feedback_DueDate   CHECK (DueDate IS NULL OR DueDate >= CAST(CreatedTime AS DATE)),
    CONSTRAINT CHK_Feedback_ResolvedDate  CHECK (ResolvedDate IS NULL OR ResolvedDate >= CAST(CreatedTime AS DATE)),
    -- only "New" may be left without an assignee
    CONSTRAINT CHK_Feedback_Assignee CHECK (FeedbackStatus = N'New' OR EmployeeID IS NOT NULL)
);
GO

-- 13b. FEEDBACK HISTORY (lịch sử xử lý khiếu nại: trạng thái cũ - mới, người xử lý, bước đang làm)
CREATE TABLE FEEDBACK_HISTORY (
    HistoryID            BIGINT IDENTITY(1,1) PRIMARY KEY,
    FeedbackID           INT NOT NULL,
    Step                 NVARCHAR(30) NULL,           -- Assign | Investigate | Respond | Escalate | Resolve | Close | Note (NULL = chỉ đổi trạng thái)
    OldStatus            NVARCHAR(50) NULL,           -- NULL = dòng ghi lúc tiếp nhận
    NewStatus            NVARCHAR(50) NOT NULL,
    OldEmployeeID        INT NULL,
    NewEmployeeID        INT NULL,
    ChangedByEmployeeID  INT NULL,                    -- lấy từ SESSION_CONTEXT; NULL = hệ thống
    ChangedTime          DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    Note                 NVARCHAR(1000) NULL,
    CONSTRAINT FK_FeedbackHistory_Feedback FOREIGN KEY (FeedbackID) REFERENCES FEEDBACK(FeedbackID) ON DELETE CASCADE,
    CONSTRAINT FK_FeedbackHistory_Changer  FOREIGN KEY (ChangedByEmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT CHK_FeedbackHistory_Step CHECK (Step IS NULL OR Step IN (N'Assign', N'Investigate', N'Respond', N'Escalate', N'Resolve', N'Close', N'Note'))
);
GO
CREATE INDEX IDX_FeedbackHistory_Feedback ON FEEDBACK_HISTORY(FeedbackID, ChangedTime);
GO

-- 13c. FAQ (danh mục câu hỏi - câu trả lời cho chatbot của quán, không dùng API ngoài)
CREATE TABLE FAQ (
    FaqID       INT IDENTITY(1,1) PRIMARY KEY,
    Question    NVARCHAR(300) NOT NULL,
    Answer      NVARCHAR(2000) NOT NULL,
    Keywords    NVARCHAR(300) NULL,          -- các từ khóa cách nhau bằng dấu phẩy, dùng để so khớp
    Topic       NVARCHAR(50)  NULL,          -- Giờ mở cửa | Địa chỉ | Món ăn | Đặt chỗ | Khiếu nại | Khác
    IsActive    BIT NOT NULL DEFAULT 1,
    SortOrder   INT NOT NULL DEFAULT 0,
    ViewCount   INT NOT NULL DEFAULT 0,
    CONSTRAINT CHK_Faq_ViewCount CHECK (ViewCount >= 0)
);
GO

-- 13d. FAQ UNANSWERED (câu hỏi chatbot không trả lời được, để quản lý bổ sung FAQ)
CREATE TABLE FAQ_UNANSWERED (
    UnansweredID        INT IDENTITY(1,1) PRIMARY KEY,
    Question            NVARCHAR(500) NOT NULL,
    AskedTime           DATETIME NOT NULL DEFAULT SYSDATETIME(),
    CustomerAccountID   INT NULL,
    IsResolved          BIT NOT NULL DEFAULT 0,
    ResolvedTime        DATETIME NULL,
    Note                NVARCHAR(500) NULL,
    CONSTRAINT FK_FaqUnanswered_CustomerAccount FOREIGN KEY (CustomerAccountID) REFERENCES CUSTOMER_ACCOUNT(CustomerAccountID),
    CONSTRAINT CHK_FaqUnanswered_Resolved CHECK (IsResolved = 0 OR ResolvedTime IS NOT NULL)
);
GO
CREATE INDEX IX_FaqUnanswered_Resolved ON FAQ_UNANSWERED(IsResolved, AskedTime DESC);
GO

-- 14. SYSTEM AUDIT LOG (who did what, when). The web app calls:
--     EXEC sp_set_session_context N'EmployeeID', <logged-in EmployeeID>;   -- right after opening the connection
CREATE TABLE AUDIT_LOG (
    LogID       BIGINT IDENTITY(1,1) PRIMARY KEY,
    LogTime   DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    EmployeeID       INT NULL,                       -- NULL = the acting user could not be determined
    TableName     NVARCHAR(50) NOT NULL,
    RecordID  INT NOT NULL,
    Action   NVARCHAR(30) NOT NULL,          -- Insert | StatusChange | Delete | Assign
    Detail    NVARCHAR(500) NULL,
    CONSTRAINT FK_AuditLog_Employee FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID)
);
GO

-- 15. APPLICATION SETTINGS. One row per key and scope:
--       EmployeeID IS NULL  -> the system-wide default, changed by a Manager
--       EmployeeID = <id>   -> that employee's own choice, which wins over the default
--     The value a user really gets is read from vw_EffectiveSettings (file 02).
CREATE TABLE SETTINGS (
    SettingID      INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID     INT NULL,
    SettingKey     NVARCHAR(50)  NOT NULL,
    SettingValue   NVARCHAR(100) NOT NULL,
    DataType       VARCHAR(20)   NOT NULL,
    Category       VARCHAR(30)   NOT NULL,
    Description    NVARCHAR(300) NULL,
    UpdatedDate    DATETIME      NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_Settings_Employee FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEE(EmployeeID),
    CONSTRAINT UQ_Settings_Scope     UNIQUE (EmployeeID, SettingKey),
    CONSTRAINT CHK_Settings_Key      CHECK (SettingKey IN (N'Language', N'Theme', N'PageSize')),
    CONSTRAINT CHK_Settings_DataType CHECK (DataType IN ('String', 'Int', 'Bool')),
    CONSTRAINT CHK_Settings_Category CHECK (Category IN ('Localization', 'Appearance', 'General')),
    CONSTRAINT CHK_Settings_Value    CHECK (
             (SettingKey = N'Language' AND DataType = 'String' AND SettingValue IN (N'vi', N'en'))
          OR (SettingKey = N'Theme'    AND DataType = 'String' AND SettingValue IN (N'light', N'dark'))
          OR (SettingKey = N'PageSize' AND DataType = 'Int'
                                       AND SettingValue NOT LIKE N'%[^0-9]%'
                                       AND TRY_CAST(SettingValue AS INT) BETWEEN 1 AND 100))
);
GO

-- Conditional UNIQUE: many customers without email are fine (a plain UNIQUE allows only one NULL row)
CREATE UNIQUE INDEX UX_Customer_Email ON CUSTOMER(Email) WHERE Email IS NOT NULL;
-- Each department has at most one manager
CREATE UNIQUE INDEX UX_Employee_DepartmentManager ON EMPLOYEE(DepartmentID) WHERE Position = N'Manager';

-- Indexes for foreign keys / frequently filtered or sorted columns
CREATE INDEX IDX_Employee_DepartmentID  ON EMPLOYEE(DepartmentID);
CREATE INDEX IDX_Customer_Owner ON CUSTOMER(OwnerEmployeeID);
CREATE INDEX IDX_Customer_CreatedDate ON CUSTOMER(CreatedDate);
CREATE INDEX IDX_Contact_EmployeeID          ON CONTACT(EmployeeID);
CREATE INDEX IDX_Contact_CustomerID_ContactTime ON CONTACT(CustomerID, ContactTime);
CREATE INDEX IDX_Care_EmployeeID         ON CARE(EmployeeID);
CREATE INDEX IDX_Care_CustomerID_CareDate  ON CARE(CustomerID, CareDate);
CREATE INDEX IDX_Care_NextAppointmentDate  ON CARE(NextAppointmentDate);
CREATE INDEX IDX_Feedback_EmployeeID         ON FEEDBACK(EmployeeID);
CREATE INDEX IDX_Feedback_CustomerID         ON FEEDBACK(CustomerID);
CREATE INDEX IDX_Feedback_Status    ON FEEDBACK(FeedbackStatus);
CREATE INDEX IDX_Feedback_DueDate   ON FEEDBACK(DueDate) INCLUDE (FeedbackStatus, Priority);
CREATE INDEX IDX_AuditLog_Table_Record     ON AUDIT_LOG(TableName, RecordID);
CREATE INDEX IDX_AuditLog_LogTime          ON AUDIT_LOG(LogTime DESC);
GO
