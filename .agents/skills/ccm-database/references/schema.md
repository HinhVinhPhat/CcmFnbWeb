# CcmFnbDB - schema reference

Sinh tự động từ CSDL đang chạy (`.\SQLEXPRESS`, database `CcmFnbDB`) ngày 09/12/2026.
Phần bảng/cột/khung nhìn/thủ tục/trigger được sinh lại, **không sửa tay**; phần quy tắc nghiệp vụ ở đầu thì viết tay.

## 0. Quy tắc ngoài code không được làm lại

- Không ghi trực tiếp các cột do trigger/CSDL sở hữu: `FEEDBACK.ResolvedDate`, `AUDIT_LOG`, các cột tính của `CUSTOMER_HEALTH_SNAPSHOT`.
- Thêm/sửa công việc chăm sóc đi qua `sp_AddCareTask`, `sp_CompleteCare`, `sp_RescheduleCare`, `sp_CancelCare`.
- Phản hồi: giao việc `sp_AssignFeedback`, đổi trạng thái `sp_UpdateFeedbackStatus`, ghi bước `sp_AddFeedbackStep`, giải quyết `sp_ResolveFeedback`, leo thang `sp_EscalateOverdueFeedback`.
- Khách: ngừng/kích hoạt `sp_SetCustomerStatus`; không xóa cứng (`trg_Customer_PreventDelete`).
- Cổng: đăng ký `sp_RegisterCustomerAccount`, duyệt `sp_ApproveCustomerAccount`, khóa/mở `sp_SetCustomerAccountStatus`, chatbot `sp_AskChatbot`.
- Đăng nhập nhân viên: xác thực mật khẩu ở ứng dụng (`PasswordHasher`); `ACCOUNT.PasswordHash` chứa hash mẫu SHA2 cho tới lần đăng nhập đầu tiên.
- Mọi kết nối phải đặt `sp_set_session_context N'EmployeeID'` để `AUDIT_LOG` ghi đúng người.
- Không tự tính lại hạn xử lý/điểm sức khỏe ở C#: đọc `vw_FeedbackSla`, `vw_CustomerHealth`, `fn_AddWorkingHours`.

## 1. Bảng

### ACCOUNT

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| AccountID | int | NO |  |
| Username | nvarchar(50) | NO |  |
| PasswordHash | varchar(255) | NO |  |
| Role | nvarchar(30) | NO |  |
| EmployeeID | int | NO |  |
| IsActive | bit | NO | 1 |

### AUDIT_LOG

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| LogID | bigint | NO |  |
| LogTime | datetime2 | NO | sysdatetime |
| EmployeeID | int | YES |  |
| TableName | nvarchar(50) | NO |  |
| RecordID | int | NO |  |
| Action | nvarchar(30) | NO |  |
| Detail | nvarchar(500) | YES |  |

### CARE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| CareID | int | NO |  |
| CustomerID | int | NO |  |
| EmployeeID | int | YES |  |
| CareDate | date | YES | getdate |
| CareType | nvarchar(80) | NO |  |
| Content | nvarchar(1000) | YES |  |
| Result | nvarchar(200) | YES |  |
| SatisfactionScore | tinyint | YES |  |
| NextAppointmentDate | date | YES |  |
| Status | nvarchar(20) | NO | N'Done' |
| AssignedEmployeeID | int | YES |  |
| ScheduledDate | date | YES |  |
| FeedbackID | int | YES |  |
| RuleID | int | YES |  |
| SourceKey | nvarchar(100) | YES |  |
| CancelReason | nvarchar(300) | YES |  |

### CARE_POLICY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| PolicyID | tinyint | NO |  |
| MaxDaysWithoutCare | int | NO |  |

### CARE_RULE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| RuleID | int | NO |  |
| RuleName | nvarchar(100) | NO |  |
| CareType | nvarchar(80) | NO |  |
| TriggerEvent | nvarchar(30) | NO |  |
| OffsetDays | int | NO | 0 |
| IsActive | bit | NO | 1 |

### CARE_TYPE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| CareTypeID | int | NO |  |
| TypeName | nvarchar(80) | NO |  |
| RequiresSurvey | bit | NO | 0 |
| IsActive | bit | NO | 1 |
| SortOrder | int | NO | 0 |

### CHAT_POLICY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| PolicyID | tinyint | NO |  |
| FirstResponseHours | int | NO |  |
| EscalateHours | int | NO |  |

### CONTACT

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| ContactID | int | NO |  |
| CustomerID | int | NO |  |
| EmployeeID | int | NO |  |
| ContactTime | datetime | NO | getdate |
| Channel | nvarchar(50) | NO |  |
| Content | nvarchar(1000) | YES |  |
| Result | nvarchar(200) | YES |  |
| Direction | nvarchar(10) | NO | N'Outbound' |
| CareID | int | YES |  |
| FeedbackID | int | YES |  |

### CONVERSATION

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| ConversationID | int | NO |  |
| CustomerID | int | NO |  |
| AssignedEmployeeID | int | YES |  |
| Status | nvarchar(10) | NO | N'Waiting' |
| OpenedTime | datetime2 | NO | sysdatetime |
| LastMessageTime | datetime2 | YES |  |
| LastCustomerMessageTime | datetime2 | YES |  |
| FirstResponseTime | datetime2 | YES |  |
| EscalationLevel | tinyint | NO | 0 |
| ClosedTime | datetime2 | YES |  |
| ClosedByEmployeeID | int | YES |  |

### CUSTOMER

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| CustomerID | int | NO |  |
| CustomerName | nvarchar(100) | NO |  |
| Email | nvarchar(100) | YES |  |
| Phone | nvarchar(15) | YES |  |
| Gender | nvarchar(10) | YES |  |
| DateOfBirth | date | YES |  |
| Address | nvarchar(255) | YES |  |
| ProvinceCode | int | YES |  |
| WardCode | int | YES |  |
| Source | nvarchar(50) | YES |  |
| CreatedDate | date | NO | getdate |
| OwnerEmployeeID | int | YES |  |
| IsActive | bit | NO | 1 |

### CUSTOMER_ACCOUNT

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| CustomerAccountID | int | NO |  |
| CustomerID | int | NO |  |
| Username | nvarchar(50) | NO |  |
| PasswordHash | varchar(255) | NO |  |
| Email | nvarchar(100) | NO |  |
| IsApproved | bit | NO | 0 |
| IsActive | bit | NO | 1 |
| CreatedDate | datetime | NO | sysdatetime |
| ApprovedByEmployeeID | int | YES |  |
| ApprovedDate | datetime | YES |  |
| RejectReason | nvarchar(300) | YES |  |
| LastLoginTime | datetime | YES |  |

### CUSTOMER_HEALTH_SNAPSHOT

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| SnapshotID | int | NO |  |
| CustomerID | int | NO |  |
| SnapshotDate | date | NO |  |
| HealthScore | int | NO |  |
| HealthStatus | nvarchar(20) | NO |  |
| RecencyPart | int | NO |  |
| SatisfactionPart | int | NO |  |
| FeedbackPart | int | NO |  |
| CreatedTime | datetime | NO | getdate |

### CUSTOMER_SURVEY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| SurveyID | int | NO |  |
| CustomerID | int | NO |  |
| CareID | int | YES |  |
| FeedbackID | int | YES |  |
| CsatScore | tinyint | NO |  |
| NpsScore | tinyint | YES |  |
| Comment | nvarchar(500) | YES |  |
| Channel | nvarchar(10) | NO | N'Portal' |
| SubmittedByEmployeeID | int | YES |  |
| SubmittedTime | datetime2 | NO | sysdatetime |

### DEPARTMENT

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| DepartmentID | int | NO |  |
| DepartmentName | nvarchar(100) | NO |  |

### EMPLOYEE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| EmployeeID | int | NO |  |
| FullName | nvarchar(100) | NO |  |
| Email | nvarchar(100) | NO |  |
| Phone | nvarchar(15) | NO |  |
| Gender | nvarchar(10) | NO |  |
| Position | nvarchar(50) | NO |  |
| DepartmentID | int | NO |  |

### FAQ

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| FaqID | int | NO |  |
| Question | nvarchar(300) | NO |  |
| Answer | nvarchar(2000) | NO |  |
| Keywords | nvarchar(300) | YES |  |
| Topic | nvarchar(50) | YES |  |
| IsActive | bit | NO | 1 |
| SortOrder | int | NO | 0 |
| ViewCount | int | NO | 0 |

### FAQ_UNANSWERED

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| UnansweredID | int | NO |  |
| Question | nvarchar(500) | NO |  |
| AskedTime | datetime | NO | sysdatetime |
| CustomerAccountID | int | YES |  |
| IsResolved | bit | NO | 0 |
| ResolvedTime | datetime | YES |  |
| Note | nvarchar(500) | YES |  |

### FEEDBACK

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| FeedbackID | int | NO |  |
| CustomerID | int | NO |  |
| EmployeeID | int | YES |  |
| CreatedTime | datetime | NO | getdate |
| FeedbackType | nvarchar(50) | NO |  |
| Content | nvarchar(2000) | YES |  |
| Priority | tinyint | NO | 2 |
| FeedbackStatus | nvarchar(50) | NO | N'New' |
| DueDate | date | YES |  |
| ResolvedDate | date | YES |  |
| Note | nvarchar(500) | YES |  |
| CauseCategory | nvarchar(30) | YES |  |
| Resolution | nvarchar(1000) | YES |  |
| RespondedToCustomer | bit | NO | 0 |
| EscalatedTime | datetime | YES |  |
| FirstResponseTime | datetime | YES |  |
| Channel | nvarchar(20) | YES |  |
| EscalationLevel | tinyint | NO | 0 |

### FEEDBACK_HISTORY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| HistoryID | bigint | NO |  |
| FeedbackID | int | NO |  |
| Step | nvarchar(30) | YES |  |
| OldStatus | nvarchar(50) | YES |  |
| NewStatus | nvarchar(50) | NO |  |
| OldEmployeeID | int | YES |  |
| NewEmployeeID | int | YES |  |
| ChangedByEmployeeID | int | YES |  |
| ChangedTime | datetime2 | NO | sysdatetime |
| Note | nvarchar(1000) | YES |  |

### HOLIDAY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| HolidayDate | date | NO |  |
| HolidayName | nvarchar(100) | NO |  |

### MESSAGE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| MessageID | bigint | NO |  |
| ConversationID | int | NO |  |
| SenderType | nvarchar(10) | NO |  |
| SenderCustomerID | int | YES |  |
| SenderEmployeeID | int | YES |  |
| Body | nvarchar(2000) | NO |  |
| SentTime | datetime2 | NO | sysdatetime |
| ReadTime | datetime2 | YES |  |

### PROVINCE

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| ProvinceCode | int | NO |  |
| ProvinceName | nvarchar(100) | NO |  |
| DivisionType | nvarchar(50) | NO |  |
| IsActive | bit | NO | 1 |

### SETTINGS

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| SettingID | int | NO |  |
| EmployeeID | int | YES |  |
| SettingKey | nvarchar(50) | NO |  |
| SettingValue | nvarchar(100) | NO |  |
| DataType | varchar(20) | NO |  |
| Category | varchar(30) | NO |  |
| Description | nvarchar(300) | YES |  |
| UpdatedDate | datetime | NO | sysdatetime |

### SLA_POLICY

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| Priority | tinyint | NO |  |
| FirstResponseHours | int | NO |  |
| ResolveHours | int | NO |  |

### WARD

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| WardCode | int | NO |  |
| ProvinceCode | int | NO |  |
| WardName | nvarchar(100) | NO |  |
| DivisionType | nvarchar(50) | NO |  |
| IsActive | bit | NO | 1 |

### WORKING_HOUR

| Cột | Kiểu | NULL | Mặc định |
|---|---|---|---|
| DayOfWeek | tinyint | NO |  |
| IsWorking | bit | NO |  |
| StartTime | time | YES |  |
| EndTime | time | YES |  |

## 2. Khung nhìn

### vw_CareAlerts

| Cột | Kiểu | NULL |
|---|---|---|
| EmployeeID | int | YES |
| AlertType | nvarchar(15) | NO |
| RefTable | nvarchar(8) | NO |
| RefID | int | NO |
| AlertDate | date | YES |
| Level | tinyint | YES |

### vw_CareSchedule

| Cột | Kiểu | NULL |
|---|---|---|
| CareID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Phone | nvarchar(15) | YES |
| EmployeeID | int | YES |
| FullName | nvarchar(100) | NO |
| CareType | nvarchar(80) | NO |
| Content | nvarchar(1000) | YES |
| NextAppointmentDate | date | YES |
| ScheduleStatus | nvarchar(8) | NO |

### vw_ConversationInbox

| Cột | Kiểu | NULL |
|---|---|---|
| ConversationID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Phone | nvarchar(15) | YES |
| OwnerEmployeeID | int | YES |
| OwnerName | nvarchar(100) | YES |
| AssignedEmployeeID | int | YES |
| AssignedName | nvarchar(100) | YES |
| Status | nvarchar(10) | NO |
| OpenedTime | datetime2 | NO |
| LastMessageTime | datetime2 | YES |
| LastCustomerMessageTime | datetime2 | YES |
| FirstResponseTime | datetime2 | YES |
| EscalationLevel | tinyint | NO |
| ClosedTime | datetime2 | YES |
| LastMessagePreview | nvarchar(80) | YES |
| LastSenderType | nvarchar(10) | YES |
| WaitingMinutes | int | YES |
| IsSlaBreached | int | NO |
| IsAwaitingReply | int | NO |
| FirstResponseHours | int | NO |
| EscalateHours | int | NO |

### vw_CustomerAccountList

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerAccountID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| CustomerEmail | nvarchar(100) | YES |
| CustomerPhone | nvarchar(15) | YES |
| Username | nvarchar(50) | NO |
| Email | nvarchar(100) | NO |
| IsApproved | bit | NO |
| IsActive | bit | NO |
| CreatedDate | datetime | NO |
| ApprovedByEmployeeID | int | YES |
| ApprovedByName | nvarchar(100) | YES |
| ApprovedDate | datetime | YES |
| RejectReason | nvarchar(300) | YES |
| LastLoginTime | datetime | YES |
| Status | nvarchar(8) | NO |
| StatusSort | int | NO |

### vw_CustomerHealth

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| OwnerEmployeeID | int | YES |
| RecencyPart | int | NO |
| SatisfactionPart | int | YES |
| FeedbackPart | int | YES |
| HealthScore | int | YES |
| HealthStatus | nvarchar(6) | NO |

### vw_CustomerHealthTrend

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| OwnerEmployeeID | int | YES |
| RecencyPart | int | NO |
| SatisfactionPart | int | YES |
| FeedbackPart | int | YES |
| HealthScore | int | YES |
| HealthStatus | nvarchar(6) | NO |
| LastSnapshotDate | date | YES |
| PreviousSnapshotDate | date | YES |
| PreviousScore | int | YES |
| ScoreChange | int | YES |

### vw_CustomerOverview

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Email | nvarchar(100) | YES |
| Phone | nvarchar(15) | YES |
| Gender | nvarchar(10) | YES |
| DateOfBirth | date | YES |
| Address | nvarchar(255) | YES |
| ProvinceCode | int | YES |
| WardCode | int | YES |
| Source | nvarchar(50) | YES |
| CreatedDate | date | NO |
| OwnerEmployeeID | int | YES |
| OwnerName | nvarchar(100) | YES |
| IsActive | bit | NO |
| ContactCount | int | YES |
| CareCount | int | YES |
| FeedbackCount | int | YES |
| OpenFeedbackCount | int | YES |
| LastContactTime | datetime | YES |
| LastCareDate | date | YES |

### vw_EffectiveSettings

| Cột | Kiểu | NULL |
|---|---|---|
| EmployeeID | int | NO |
| FullName | nvarchar(100) | NO |
| DepartmentID | int | NO |
| SettingKey | nvarchar(50) | NO |
| SettingValue | nvarchar(100) | NO |
| IsOverridden | int | NO |
| DataType | varchar(20) | NO |
| Category | varchar(30) | NO |
| Description | nvarchar(300) | YES |
| UpdatedDate | datetime | YES |

### vw_FeedbackSla

| Cột | Kiểu | NULL |
|---|---|---|
| FeedbackID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Priority | tinyint | NO |
| FeedbackStatus | nvarchar(50) | NO |
| EmployeeID | int | YES |
| FullName | nvarchar(100) | YES |
| CreatedTime | datetime | NO |
| DueDate | date | YES |
| FirstResponseTime | datetime | YES |
| EscalationLevel | tinyint | NO |
| FirstResponseDueTime | datetime2 | YES |
| FirstResponseBreached | int | NO |
| IsOverdue | int | NO |
| HoursUntilDue | int | YES |

### vw_InteractionHistory

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| LogTime | datetime | YES |
| Category | nvarchar(8) | NO |
| SubType | nvarchar(80) | YES |
| Content | nvarchar(2000) | YES |
| Result | nvarchar(200) | YES |
| EmployeeID | int | YES |
| FullName | nvarchar(100) | YES |

### vw_MyCareTasks

| Cột | Kiểu | NULL |
|---|---|---|
| CareID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Phone | nvarchar(15) | YES |
| AssignedEmployeeID | int | YES |
| AssignedName | nvarchar(100) | NO |
| CareType | nvarchar(80) | NO |
| Content | nvarchar(1000) | YES |
| ScheduledDate | date | YES |
| DaysUntilDue | int | YES |
| ScheduleStatus | nvarchar(8) | NO |
| FeedbackID | int | YES |
| RuleID | int | YES |
| RuleName | nvarchar(100) | YES |

### vw_NeglectedCustomers

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Phone | nvarchar(15) | YES |
| OwnerEmployeeID | int | YES |
| OwnerName | nvarchar(100) | YES |
| LastCareDate | date | YES |
| DaysSinceCare | int | YES |
| MaxDaysWithoutCare | int | NO |
| DaysOverLimit | int | YES |

### vw_OpenFeedback

| Cột | Kiểu | NULL |
|---|---|---|
| FeedbackID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| FeedbackType | nvarchar(50) | NO |
| Content | nvarchar(2000) | YES |
| Priority | tinyint | NO |
| PriorityName | nvarchar(6) | NO |
| FeedbackStatus | nvarchar(50) | NO |
| EmployeeID | int | YES |
| FullName | nvarchar(100) | YES |
| CreatedTime | datetime | NO |
| DueDate | date | YES |
| CauseCategory | nvarchar(30) | YES |
| Resolution | nvarchar(1000) | YES |
| RespondedToCustomer | bit | NO |
| EscalatedTime | datetime | YES |
| IsEscalated | int | NO |
| IsOverdue | int | NO |

### vw_PendingSurvey

| Cột | Kiểu | NULL |
|---|---|---|
| CareID | int | NO |
| CustomerID | int | NO |
| CustomerName | nvarchar(100) | NO |
| Email | nvarchar(100) | YES |
| CareType | nvarchar(80) | NO |
| EventDate | date | YES |
| EmployeeID | int | YES |
| EmployeeName | nvarchar(100) | YES |

### vw_SatisfactionScores

| Cột | Kiểu | NULL |
|---|---|---|
| CustomerID | int | NO |
| EventDate | date | YES |
| Csat | tinyint | YES |
| Nps | tinyint | YES |
| Source | nvarchar(6) | NO |
| EmployeeID | int | YES |

### vw_SystemSettings

| Cột | Kiểu | NULL |
|---|---|---|
| SettingKey | nvarchar(50) | NO |
| SettingValue | nvarchar(100) | NO |
| DataType | varchar(20) | NO |
| Category | varchar(30) | NO |
| Description | nvarchar(300) | YES |
| UpdatedDate | datetime | NO |

## 3. Thủ tục

- `sp_AddCareTask` - @CustomerID int, @AssignedEmployeeID int, @CareType nvarchar, @ScheduledDate date, @Content nvarchar, @FeedbackID int
- `sp_AddFeedbackStep` - @FeedbackID int, @EmployeeID int, @Step nvarchar, @Note nvarchar, @CauseCategory nvarchar, @Resolution nvarchar
- `sp_ApproveCustomerAccount` - @CustomerAccountID int, @EmployeeID int, @Approve bit, @Reason nvarchar
- `sp_AskChatbot` - @Question nvarchar, @CustomerAccountID int
- `sp_AssignConversation` - @ConversationID int, @EmployeeID int, @ActorEmployeeID int
- `sp_AssignFeedback` - @FeedbackID int, @EmployeeID int, @Note nvarchar
- `sp_CancelCare` - @CareID int, @Reason nvarchar
- `sp_CareDashboard` -  , _ C, m p, t ,  
- `sp_CareKpiReport` -  , _ C, e a, t ,  
- `sp_CloseConversation` - @ConversationID int, @EmployeeID int
- `sp_CompleteCare` - @CareID int, @EmployeeID int, @Result nvarchar, @Content nvarchar, @SatisfactionScore tinyint, @NextScheduledDate date, @NextCareType nvarchar
- `sp_DashboardSummary` - (không tham số)
- `sp_EscalateOverdueFeedback` - (không tham số)
- `sp_GenerateCareTasks` - @LookaheadDays int, @GraceDays int
- `sp_GlobalSearch` - @Keyword nvarchar, @Role nvarchar, @Take int
- `sp_MonthlyCareStats` -  , _ M, e a, t ,  
- `sp_RegisterCustomerAccount` - @FullName nvarchar, @Email nvarchar, @Phone nvarchar, @Username nvarchar, @PasswordHash varchar, @CustomerAccountID int
- `sp_RescheduleCare` - @CareID int, @NewDate date, @AssignedEmployeeID int
- `sp_ResolveFeedback` - @FeedbackID int, @EmployeeID int, @CauseCategory nvarchar, @Resolution nvarchar, @RespondedToCustomer bit
- `sp_RunCareJobs` - (không tham số)
- `sp_RunChatJobs` - (không tham số)
- `sp_SearchCustomer` - @Keyword nvarchar, @OwnerEmployeeID int, @ActiveOnly bit, @PageNumber int, @PageSize int, @SortBy nvarchar, @SortDesc bit
- `sp_SendCustomerMessage` - @CustomerID int, @Body nvarchar
- `sp_SendStaffMessage` - @ConversationID int, @EmployeeID int, @Body nvarchar
- `sp_SetCustomerAccountStatus` - @CustomerAccountID int, @IsActive bit
- `sp_SetCustomerStatus` - @CustomerID int, @IsActive bit
- `sp_SnapshotCustomerHealth` -  , _ S, n a, t e,  
- `sp_StartConversationByStaff` - @CustomerID int, @EmployeeID int, @Body nvarchar
- `sp_SubmitSurvey` - @CustomerID int, @CsatScore tinyint, @NpsScore tinyint, @Comment nvarchar, @CareID int, @FeedbackID int, @Channel nvarchar, @EmployeeID int
- `sp_UpdateFeedbackStatus` - @FeedbackID int, @Status nvarchar, @Note nvarchar

## 4. Trigger

| Bảng | Trigger |
|---|---|
| ACCOUNT | trg_Account_AuditLog |
| CARE | trg_Care_ValidateLinks |
| CARE | trg_Care_ValidateSatisfaction |
| CONTACT | trg_Contact_ValidateLinks |
| CUSTOMER | trg_Customer_CancelCareOnDeactivate |
| CUSTOMER | trg_Customer_PreventDelete |
| CUSTOMER_ACCOUNT | trg_CustomerAccount_AuditLog |
| CUSTOMER_SURVEY | trg_Survey_LowScore |
| EMPLOYEE | trg_Employee_AuditLog |
| FEEDBACK | trg_Feedback_FillResolvedDate |
| FEEDBACK | trg_Feedback_AuditLog |
| FEEDBACK | trg_Feedback_SetDueBySLA |
| FEEDBACK | trg_Feedback_History |
| MESSAGE | trg_Message_Validate |

## 5. Ràng buộc CHECK

- **ACCOUNT**: CHK_Account_Role
- **CARE**: CHK_Care_CancelShape, CHK_Care_DoneShape, CHK_Care_NextAppointment, CHK_Care_PlannedShape, CHK_Care_SatisfactionScore, CHK_Care_ScoreDone, CHK_Care_Status
- **CARE_POLICY**: CHK_CarePolicy_Days, CHK_CarePolicy_Single
- **CARE_RULE**: CHK_CareRule_Event, CHK_CareRule_Offset
- **CHAT_POLICY**: CHK_ChatPolicy_Hours, CHK_ChatPolicy_Single
- **CONTACT**: CHK_Contact_Channel, CHK_Contact_Direction
- **CONVERSATION**: CHK_Conversation_Closed, CHK_Conversation_Escalation, CHK_Conversation_Open, CHK_Conversation_Response, CHK_Conversation_Status
- **CUSTOMER**: CHK_Customer_Contact, CHK_Customer_DateOfBirth, CHK_Customer_Email, CHK_Customer_Gender, CHK_Customer_Phone
- **CUSTOMER_ACCOUNT**: CHK_CustomerAccount_Email
- **CUSTOMER_HEALTH_SNAPSHOT**: CHK_CustomerHealthSnapshot_Score, CHK_CustomerHealthSnapshot_Status
- **CUSTOMER_SURVEY**: CHK_Survey_Actor, CHK_Survey_Channel, CHK_Survey_Csat, CHK_Survey_Nps, CHK_Survey_OneSource
- **EMPLOYEE**: CHK_Employee_Email, CHK_Employee_Gender, CHK_Employee_Phone, CHK_Employee_Position
- **FAQ**: CHK_Faq_ViewCount
- **FAQ_UNANSWERED**: CHK_FaqUnanswered_Resolved
- **FEEDBACK**: CHK_Feedback_Assignee, CHK_Feedback_Cause, CHK_Feedback_Channel, CHK_Feedback_DueDate, CHK_Feedback_Escalation, CHK_Feedback_Priority, CHK_Feedback_ResolvedDate, CHK_Feedback_Status, CHK_Feedback_Type
- **FEEDBACK_HISTORY**: CHK_FeedbackHistory_Step
- **MESSAGE**: CHK_Message_Body, CHK_Message_Read, CHK_Message_Sender, CHK_Message_SenderType
- **SETTINGS**: CHK_Settings_Category, CHK_Settings_DataType, CHK_Settings_Key, CHK_Settings_Value
- **SLA_POLICY**: CHK_Sla_Hours, CHK_Sla_Priority
- **WORKING_HOUR**: CHK_WorkingHour_Day, CHK_WorkingHour_Time

## 6. Chỉ mục duy nhất

- UX_Survey_Care (CUSTOMER_SURVEY)
- UX_Survey_Feedback (CUSTOMER_SURVEY)
- UX_Care_RuleEvent (CARE)
- UQ_Settings_Scope (SETTINGS)
- UQ_CustomerHealthSnapshot_Day (CUSTOMER_HEALTH_SNAPSHOT)
- UQ__DEPARTME__D949CC340062A6F1 (DEPARTMENT)
- UQ__EMPLOYEE__5C7E359EB50C4899 (EMPLOYEE)
- UQ__EMPLOYEE__A9D105340863D80A (EMPLOYEE)
- UX_Employee_DepartmentManager (EMPLOYEE)
- UX_Conversation_OpenCustomer (CONVERSATION)
- UQ__ACCOUNT__7AD04FF0A2E8EB5C (ACCOUNT)
- UQ__ACCOUNT__536C85E4158466BD (ACCOUNT)
- UX_Customer_Email (CUSTOMER)
- UQ__CUSTOMER__A9D10534AA6F03B6 (CUSTOMER_ACCOUNT)
- UQ__CUSTOMER__536C85E46280801A (CUSTOMER_ACCOUNT)
- UQ__CUSTOMER__A4AE64B913E63BA2 (CUSTOMER_ACCOUNT)
- UQ__CARE_TYP__D4E7DFA840CB3D63 (CARE_TYPE)
- UQ__CARE_RUL__B88BAC0E686B9ECB (CARE_RULE)
