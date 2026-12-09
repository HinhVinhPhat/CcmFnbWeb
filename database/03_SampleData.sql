/* =====================================================================
   File 3/5: Sample data - QUAN AN PHO XANH (TP.HCM)
   Run AFTER 01_CreateTables.sql and 02_Function_View_Proc_Trigger.sql.
   - Only customer care exists: no contracts, invoices, products or service requests.
     Every customer is an individual (name, gender, date of birth, phone/email).
   - Every date is relative to "today" (a negative number of days = past, positive = future),
     so whenever you run it the screens have data: care tasks that are overdue / today /
     upcoming (created by file 07 from NextAppointmentDate), overdue and open feedback,
     one escalated complaint, a customer account waiting for approval, FAQ for the chatbot.
   - Chat conversations are seeded by file 06, which runs after this one.
   ===================================================================== */
USE CcmFnbDB;
GO
SET NOCOUNT ON;
-- Record the audit log as employee 1 while loading (the loading log is cleared at the end of this file)
EXEC sp_set_session_context @key = N'EmployeeID', @value = 1;
GO

-- 1. DEPARTMENT
INSERT INTO DEPARTMENT (DepartmentName) VALUES
(N'Ban giám đốc'),
(N'Phòng Chăm sóc khách hàng'),
(N'Phòng Phục vụ'),
(N'Phòng Bếp'),
(N'Phòng Thu ngân');
GO

-- 2. EMPLOYEE
INSERT INTO EMPLOYEE (FullName, Email, Phone, Gender, Position, DepartmentID) VALUES
(N'Nguyễn Văn An',    'john.smith@customercare.com',    '0901111111', N'Male',   N'Manager', 1),
(N'Trần Thị Mai',     'mary.johnson@customercare.com',  '0902222222', N'Female', N'Staff',   2),
(N'Lê Minh Đức',      'david.brown@customercare.com',   '0903333333', N'Male',   N'Staff',   2),
(N'Phạm Thu Hà',      'susan.davis@customercare.com',   '0904444444', N'Female', N'Manager', 3),
(N'Hoàng Văn Phúc',   'peter.wilson@customercare.com',  '0905555555', N'Male',   N'Staff',   4),
(N'Vũ Thị Lan',       'linda.moore@customercare.com',   '0906666666', N'Female', N'Staff',   5),
(N'Đặng Quốc Khánh',  'kevin.taylor@customercare.com',  '0907777777', N'Male',   N'Staff',   2),
(N'Bùi Thị Hồng',     'helen.anderson@customercare.com','0908888888', N'Female', N'Staff',   2);
GO

-- 3. ACCOUNT (demo password: 123456, SHA2-256 without salt for demo purposes only.
--    The application upgrades the hash to PasswordHasher on the first successful sign-in)
INSERT INTO ACCOUNT (Username, PasswordHash, Role, EmployeeID) VALUES
(N'john',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Manager', 1),
(N'mary',   CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Sales',   2),
(N'kevin',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Sales',   7),
(N'david',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Support', 3),
(N'susan',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Manager', 4),
(N'helen',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Support', 8),
(N'peter',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Support', 5),
(N'linda',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'Support', 6);
GO

-- 4. APPLICATION SETTINGS
--    EmployeeID = NULL is the system-wide default. A personal row (EmployeeID = that employee) is
--    created by the application when somebody picks a different language or theme, and it wins over
--    the default. vw_EffectiveSettings (file 02) reads the fallback rule.
INSERT INTO SETTINGS (EmployeeID, SettingKey, SettingValue, DataType, Category, Description) VALUES
(NULL, N'Language', N'vi',    'String', 'Localization', N'Ngôn ngữ hiển thị mặc định (vi / en)'),
(NULL, N'Theme',    N'light', 'String', 'Appearance',   N'Chế độ hiển thị mặc định (light / dark)'),
(NULL, N'PageSize', N'20',    'Int',    'General',      N'Số dòng mỗi trang của các danh sách (1..100)');
GO

-- 5. CARE TYPE catalogue (Manager can extend it in /admin/care-types;
--    file 07 adds Welcome / FollowUp / PeriodicCheck for the automatic rules)
INSERT INTO CARE_TYPE (TypeName, RequiresSurvey, IsActive, SortOrder) VALUES
(N'Birthday',  0, 1, 1),
(N'AfterMeal', 0, 1, 2),
(N'Survey',    1, 1, 3),
(N'ThankYou',  0, 1, 4),
(N'Other',     0, 1, 5);
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @today DATETIME = CAST(CAST(GETDATE() AS DATE) AS DATETIME);

-- 6. CUSTOMER (khách cá nhân của quán)
INSERT INTO CUSTOMER (CustomerName, Email, Phone, Gender, DateOfBirth, Address, Source, CreatedDate, OwnerEmployeeID)
SELECT v.CustomerName, v.Email, v.Phone, v.Gender, CAST(v.DateOfBirth AS DATE), v.Address, v.Source,
       DATEADD(DAY, v.CreatedOffset, @today), v.OwnerEmployeeID
FROM (VALUES
 (1,  N'Nguyễn Thị Thu',    N'abc@mail.com',      N'0911111111', N'Female', '1990-05-12', N'12 Nguyễn Trãi, Phường Bến Thành, Quận 1',        N'Facebook',    -600, 2),
 (2,  N'Trần Quốc Bảo',     N'bao.tran@mail.com',  N'0922222222', N'Male',   '1985-08-20', N'78 Điện Biên Phủ, Phường Võ Thị Sáu, Quận 3',     N'Referral',  -540, 7),
 (3,  N'Lê Ngọc Diệp',      N'emily@mail.com',     N'0933333333', N'Female', '1992-11-30', N'102 Cách Mạng Tháng 8, Phường 7, Quận 10',        N'Website',     -420, 2),
 (4,  N'Phạm Minh Tuấn',    N'tuan.pham@mail.com', N'0944444444', N'Male',   '1988-03-07', N'26 Lý Thường Kiệt, Phường 7, Quận 10',            N'Phone',  -380, 2),
 (5,  N'Đỗ Khánh Linh',     N'olivia@mail.com',    N'0955555555', N'Female', '1995-07-15', N'50 Bà Huyện Thanh Quan, Phường 6, Quận 3',        N'Website',     -300, 7),
 (6,  N'Võ Hoàng Yến',      N'yen.vo@mail.com',    N'0966666666', N'Female', '1998-02-18', N'38 Lê Lợi, Phường Bến Nghé, Quận 1',              N'Event',     -250, 2),
 (7,  N'Bùi Thanh Tùng',    N'tung.bui@mail.com',  N'0977777777', N'Male',   '1982-12-01', N'14 Pasteur, Phường Nguyễn Thái Bình, Quận 1',     N'Facebook',        -200, 7),
 (8,  N'Ngô Thị Hạnh',      N'hanh.ngo@mail.com',  N'0988888888', N'Female', '1993-09-09', N'90 Võ Văn Tần, Phường 6, Quận 3',                 N'Facebook',    -150, 2),
 (9,  N'Đặng Văn Hùng',     N'hung.dang@mail.com', N'0999999999', N'Male',   '1979-04-25', N'56 Trần Hưng Đạo, Phường 7, Quận 5',              N'Referral',  -120, 7),
 (10, N'Lý Thu Trang',      N'trang.ly@mail.com',  N'0901234567', N'Female', '2000-06-06', N'20 Cao Thắng, Phường 4, Quận 3',                  N'Website',      -90, 2),
 (11, N'Trương Công Định',  N'dinh.truong@mail.com', N'0912345678', N'Male', '1975-10-10', N'135 Sư Vạn Hạnh, Phường 12, Quận 10',             N'Phone',   -60, 7),
 (12, N'Mai Phương Thảo',   N'thao.mai@mail.com',  N'0923456789', N'Female', '1997-01-21', N'48 Hai Bà Trưng, Phường Tân Định, Quận 1',        N'Facebook',     -30, 2)
) v(Seq, CustomerName, Email, Phone, Gender, DateOfBirth, Address, Source, CreatedOffset, OwnerEmployeeID)
ORDER BY v.Seq;

-- 6b. CUSTOMER PORTAL ACCOUNTS (demo password: 123456; olivia is waiting for approval)
INSERT INTO CUSTOMER_ACCOUNT (CustomerID, Username, PasswordHash, Email, IsApproved, ApprovedByEmployeeID, ApprovedDate) VALUES
(1, N'abc',    CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'abc@mail.com',    1, 1, SYSDATETIME()),
(3, N'emily',  CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'emily@mail.com',  1, 1, SYSDATETIME()),
(5, N'olivia', CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', N'123456'), 2), N'olivia@mail.com', 0, NULL, NULL);

-- 7. CONTACT HISTORY (DayOffset = days relative to today, Hour = hour of the day)
INSERT INTO CONTACT (CustomerID, EmployeeID, ContactTime, Channel, Content, Result)
SELECT v.CustomerID, v.EmployeeID, DATEADD(HOUR, v.Hour, DATEADD(DAY, v.DayOffset, @today)), v.Channel, v.Content, v.Result
FROM (VALUES
 (1,  2, -600,  9, N'Other', N'Khách nhắn trang hỏi giờ mở cửa',                        N'Đã trả lời và mời khách ghé quán'),
 (1,  2, -590, 19, N'Phone',    N'Gọi xác nhận đặt bàn 4 người tối thứ Bảy',              N'Đã giữ bàn'),
 (1,  3,  -60, 10, N'Phone',    N'Khảo sát sau buổi tiệc gia đình',                       N'Khách rất hài lòng'),
 (1,  3,   -5, 15, N'Zalo',     N'Chúc mừng sinh nhật, gửi voucher 10%',                  N'Khách cảm ơn'),
 (2,  7, -540, 11, N'InPerson', N'Tư vấn gói tiệc gia đình 20 khách',                     N'Khách chọn set menu 8 món'),
 (2,  7,  -10, 18, N'Phone',    N'Hỏi thăm sau bữa tiệc',                                 N'Khách hẹn quay lại cuối tháng'),
 (3,  2, -420, 14, N'Zalo',     N'Khách hỏi món chay cho tiệc gia đình',                  N'Đã gửi thực đơn chay'),
 (3,  3,   -3, 10, N'Phone',    N'Nhắc khách thử thực đơn mùa mới',                       N'Khách hẹn cuối tuần'),
 (4,  2, -380, 12, N'Phone',    N'Đặt bàn trưa 6 người cho khách ăn trưa văn phòng',      N'Đã giữ bàn'),
 (4,  2,  -25, 20, N'InPerson', N'Xin lỗi và xử lý phản hồi về thái độ phục vụ',          N'Khách ghi nhận, hài lòng'),
 (5,  8, -300,  9, N'Other', N'Khách nhắn trang hỏi chương trình khuyến mãi',          N'Đã gửi ưu đãi tháng'),
 (5,  8,   -2, 11, N'Email',    N'Cảm ơn khách đã góp ý về không gian',                   N'Khách phản hồi tích cực'),
 (6,  2, -250, 19, N'InPerson', N'Tư vấn đặt tiệc sinh nhật 30 khách',                    N'Khách sẽ chốt trong tuần'),
 (7,  7, -200, 12, N'Phone',    N'Hỏi về giá set tiệc cuối tuần',                         N'Đã báo giá'),
 (8,  2, -150, 16, N'Other', N'Khách hỏi chỗ đậu xe máy',                               N'Đã hướng dẫn bãi xe đối diện'),
 (9,  7, -120, 13, N'Phone',    N'Mời khách dùng thử món mới',                            N'Khách quan tâm'),
 (10, 2,  -90, 10, N'Zalo',     N'Nhắc khách chương trình ưu đãi sinh nhật tháng 6',     N'Khách sẽ ghé'),
 (11, 7,  -60, 18, N'InPerson', N'Tiếp nhận góp ý về thời gian chờ bàn',                  N'Đã xin lỗi và hẹn bù'),
 (12, 2,  -30, 15, N'Phone',    N'Giới thiệu set tiệc cuối tuần',                         N'Khách hẹn xem thực đơn')
) v(CustomerID, EmployeeID, DayOffset, Hour, Channel, Content, Result)
ORDER BY v.DayOffset, v.CustomerID;

-- 8. CUSTOMER CARE (history rows; the last NextAppointmentDate of each customer becomes a
--    Planned task in file 07 - that gives today / overdue / upcoming demo tasks)
INSERT INTO CARE (CustomerID, EmployeeID, CareDate, CareType, Content, Result, SatisfactionScore, NextAppointmentDate)
SELECT v.CustomerID, v.EmployeeID, DATEADD(DAY, v.CareOffset, @today), v.CareType, v.Content, v.Result, v.Score,
       DATEADD(DAY, v.EndOffset, @today)
FROM (VALUES
 (1,  3,  -60, N'Survey',    N'Gọi điện khảo sát sau buổi tiệc gia đình',          N'Khách rất hài lòng',       5,    NULL),
 (1,  3,  -20, N'AfterMeal', N'Gọi hỏi thăm sau bữa tối cuối tuần',                 N'Khách khen món mới',       NULL, NULL),
 (1,  3,   -5, N'Birthday',  N'Gửi thiệp chúc mừng sinh nhật và voucher 10%',       N'Khách cảm ơn',             NULL, 0),
 (2,  7,  -90, N'Survey',    N'Khảo sát sau tiệc gia đình 20 khách',                N'Khách hài lòng',           4,    NULL),
 (2,  7,  -10, N'AfterMeal', N'Hỏi thăm chất lượng tiệc sinh nhật',                 N'Khách hẹn quay lại',       NULL, 3),
 (3,  3,  -45, N'Survey',    N'Khảo sát sau buổi ăn chay gia đình',                  N'Khách rất hài lòng',       5,    NULL),
 (3,  3,   -3, N'AfterMeal', N'Nhắc khách thử thực đơn mùa mới',                     N'Khách hẹn cuối tuần',      NULL, -3),
 (4,  2,  -30, N'Survey',    N'Khảo sát khách ăn trưa văn phòng',                    N'Khách góp ý thêm món',     4,    NULL),
 (4,  2,  -25, N'AfterMeal', N'Xin lỗi và mời khách quay lại sau phản hồi',          N'Khách đã hài lòng',        NULL, 6),
 (5,  8,   -2, N'ThankYou',  N'Cảm ơn khách đã góp ý về không gian',                 N'Khách vui vẻ',             NULL, 1),
 (6,  8, -150, N'Survey',    N'Khảo sát sau tiệc sinh nhật 30 khách',                N'Khách bình thường',        3,    NULL),
 (7,  7,  -15, N'AfterMeal', N'Giải thích giá set tiệc và tặng ưu đãi lần sau',       N'Khách chấp nhận',          NULL, NULL)
) v(CustomerID, EmployeeID, CareOffset, CareType, Content, Result, Score, EndOffset)
ORDER BY v.CareOffset, v.CustomerID;

-- 9. FEEDBACK / COMPLAINTS (the complaint-resolution workflow is demonstrated at every step;
--    feedback 4 is the overdue case that was escalated to the manager)
INSERT INTO FEEDBACK (CustomerID, EmployeeID, CreatedTime, FeedbackType, Content, Priority, FeedbackStatus,
                      DueDate, ResolvedDate, Note, CauseCategory, Resolution, RespondedToCustomer, EscalatedTime)
SELECT v.CustomerID, v.EmployeeID, DATEADD(HOUR, v.Hour, DATEADD(DAY, v.CreatedOffset, @today)), v.FeedbackType,
       v.Content, v.Priority, v.FeedbackStatus,
       DATEADD(DAY, v.DueOffset, @today), DATEADD(DAY, v.ResolvedOffset, @today), v.Note,
       v.CauseCategory, v.Resolution, v.Responded, DATEADD(DAY, v.EscalatedOffset, @today)
FROM (VALUES
 (1, 3,   -12, 10, N'Complaint',       N'Món bò lúc lắc hôm qua bị nguội và lên chậm 30 phút',         1, N'Closed',     -11, -12, N'Đã xử lý và xin lỗi khách',        N'Food',    N'Xin lỗi khách, tặng voucher 10% cho lần ghé sau', 1, NULL),
 (2, 8,    -5, 18, N'Complaint',       N'Phòng tiệc máy lạnh không mát, khách nóng không thoải mái',    1, N'Resolved',    -4,  -4, N'Đã bảo trì dàn lạnh',             N'Space',   N'Bảo trì dàn lạnh ngay trong ngày, tặng tráng miệng', 1, NULL),
 (3, 8,    -8,  9, N'Suggestion',      N'Nên thêm món chay cố định vào thực đơn',                       3, N'InProgress',   5, NULL, N'Chuyển bếp nghiên cứu',           NULL,       NULL, 0, NULL),
 (4, 3,    -6, 20, N'Complaint',       N'Nhân viên phục vụ tỏ thái độ khi khách góp ý',                 1, N'InProgress',  -2, NULL, N'Quá hạn xử lý, đã leo thang',      N'Service', NULL, 0, -1),
 (5, NULL, -1, 11, N'GeneralFeedback', N'Không gian ồn vào giờ cao điểm, nên bố trí khu yên tĩnh',      2, N'New',          2, NULL, N'Chưa phân công',                  NULL,       NULL, 0, NULL),
 (6, 8,   -20, 19, N'Compliment',      N'Bạn phục vụ Linh rất dễ thương, món ăn ngon',                  3, N'Closed',     -19, -20, N'Đã ghi nhận lời khen',            NULL,       NULL, 1, NULL),
 (7, 2,   -15, 12, N'Complaint',       N'Giá set tiệc tăng so với lần trước mà khẩu phần ít hơn',       2, N'Resolved',   -14, -14, N'Đã giải thích giá mùa cao điểm',   N'Price',   N'Giải thích giá mùa cao điểm, giảm 5% cho lần đặt sau', 1, NULL),
 (8, 3,   -30, 18, N'Complaint',       N'Đặt bàn 7 giờ nhưng 7 giờ 30 mới có bàn',                      1, N'Closed',     -29, -30, N'Đã sắp xếp lại quy trình giữ bàn', N'Service', N'Sắp xếp lại quy trình giữ bàn, tặng món khai vị', 1, NULL),
 (9, 7,    -3, 10, N'Suggestion',      N'Nên có thêm chỗ đậu xe máy cho khách',                         3, N'InProgress',   4, NULL, N'Đang xem bãi xe đối diện',        NULL,       NULL, 0, NULL)
) v(CustomerID, EmployeeID, CreatedOffset, Hour, FeedbackType, Content, Priority, FeedbackStatus,
    DueOffset, ResolvedOffset, Note, CauseCategory, Resolution, Responded, EscalatedOffset)
ORDER BY v.CreatedOffset, v.CustomerID;

-- 9b. COMPLAINT-RESOLUTION TIMELINE (the steps already performed, shown on the feedback screen)
INSERT INTO FEEDBACK_HISTORY (FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID,
                              ChangedByEmployeeID, ChangedTime, Note)
SELECT v.FeedbackID, v.Step, v.OldStatus, v.NewStatus, v.OldEmployeeID, v.NewEmployeeID,
       v.ActorID, DATEADD(HOUR, v.Hour, DATEADD(DAY, v.DayOffset, @today)), v.Note
FROM (VALUES
 (1, N'Assign',      N'New',        N'InProgress', NULL, 3,    3, -12, 11, N'Phân công bạn Đức xử lý'),
 (1, N'Investigate', N'InProgress', N'InProgress', 3,    3,    3, -12, 14, N'Bếp xác nhận món ra trễ do quá tải'),
 (1, N'Respond',     N'InProgress', N'InProgress', 3,    3,    3, -12, 15, N'Đã gọi xin lỗi khách'),
 (1, N'Close',       N'Resolved',   N'Closed',     3,    3,    3, -12, 16, N'Khách đồng ý với hướng xử lý'),
 (2, N'Assign',      N'New',        N'InProgress', NULL, 8,    2,  -5, 19, N'Chuyển chị Hồng phụ trách'),
 (2, N'Investigate', N'InProgress', N'InProgress', 8,    8,    8,  -4,  9, N'Dàn lạnh thiếu gas, đã gọi thợ'),
 (2, N'Respond',     N'InProgress', N'InProgress', 8,    8,    8,  -4, 10, N'Đã báo khách, tặng tráng miệng'),
 (3, N'Assign',      N'New',        N'InProgress', NULL, 8,    2,  -8, 10, N'Chuyển bếp nghiên cứu thực đơn'),
 (4, N'Assign',      N'New',        N'InProgress', NULL, 3,    3,  -6, 21, N'Phân công bạn Đức'),
 (4, N'Investigate', N'InProgress', N'InProgress', 3,    3,    3,  -5,  9, N'Đã mời khách quay lại, xin lỗi trực tiếp'),
 (4, N'Escalate',    N'InProgress', N'InProgress', 3,    3,    1,  -1, 18, N'Quá hạn 2 ngày, báo quản lý'),
 (7, N'Assign',      N'New',        N'InProgress', NULL, 2,    2, -15, 13, N'Chuyển chị Mai xử lý'),
 (7, N'Investigate', N'InProgress', N'InProgress', 2,    2,    2, -14,  9, N'Đối chiếu báo giá mùa cao điểm'),
 (7, N'Resolve',     N'InProgress', N'Resolved',   2,    2,    2, -14, 10, N'Đã giải thích và tặng ưu đãi'),
 (8, N'Assign',      N'New',        N'InProgress', NULL, 3,    3, -30, 19, N'Phân công bạn Đức'),
 (8, N'Resolve',     N'InProgress', N'Resolved',   3,    3,    3, -30, 21, N'Đã sắp xếp lại quy trình và xin lỗi'),
 (9, N'Assign',      N'New',        N'InProgress', NULL, 7,    7,  -3, 11, N'Chuyển anh Khánh xem chỗ đậu xe')
) v(FeedbackID, Step, OldStatus, NewStatus, OldEmployeeID, NewEmployeeID, ActorID, DayOffset, Hour, Note)
ORDER BY v.FeedbackID, v.DayOffset, v.Hour;

COMMIT TRANSACTION;
GO

-- 10. FAQ for the chatbot (no external API: the bot answers from this catalogue)
INSERT INTO FAQ (Question, Answer, Keywords, Topic, IsActive, SortOrder, ViewCount) VALUES
(N'Quán mở cửa lúc mấy giờ?',
 N'Quán ăn Phố Xanh mở cửa hằng ngày từ 10:00 đến 22:00, kể cả ngày lễ. Bếp ngừng nhận món mới lúc 21:30.',
 N'giờ mở cửa,mở cửa,đóng cửa,mấy giờ,lịch làm việc', N'Giờ mở cửa', 1, 1, 15),
(N'Địa chỉ quán ở đâu?',
 N'Quán ở 12 Nguyễn Trãi, Phường Bến Thành, Quận 1, TP.HCM. Quán có chỗ đậu xe máy ở bãi đối diện.',
 N'địa chỉ,ở đâu,đường nào,chỗ nào,vị trí', N'Địa chỉ', 1, 2, 12),
(N'Đặt bàn bằng cách nào?',
 N'Bạn gọi 0901 234 567 hoặc nhắn cho quán qua Zalo/Facebook. Quán giữ bàn 15 phút kể từ giờ đặt.',
 N'đặt bàn,đặt chỗ,giữ bàn,số điện thoại,hotline', N'Đặt chỗ', 1, 3, 20),
(N'Quán có món chay không?',
 N'Có. Quán có set chay 8 món và thực đơn chay riêng, bạn báo trước khi đặt bàn để bếp chuẩn bị.',
 N'món chay,chay,thực đơn chay,ăn chay', N'Món ăn', 1, 4, 9),
(N'Quán nhận đặt tiệc sinh nhật không?',
 N'Quán nhận đặt tiệc sinh nhật, tiệc gia đình từ 10 khách. Bạn đặt trước ít nhất 2 ngày để quán chuẩn bị.',
 N'tiệc,sinh nhật,đặt tiệc,tiệc gia đình,sự kiện', N'Đặt chỗ', 1, 5, 7),
(N'Quán thanh toán bằng cách nào?',
 N'Quán nhận tiền mặt, chuyển khoản và thẻ/ví điện tử. Xuất hóa đơn cho đoàn đông nếu bạn báo trước.',
 N'thanh toán,chuyển khoản,thẻ,ví điện tử,trả tiền', N'Thanh toán', 1, 6, 5),
(N'Chỗ đậu xe ở đâu?',
 N'Xe máy gửi ở bãi đối diện quán; ô tô gửi ở bãi giữ xe cách quán 100m. Quán có nhân viên hướng dẫn.',
 N'đậu xe,gửi xe,bãi xe,chỗ đậu,parking', N'Địa chỉ', 1, 7, 6),
(N'Quán có chương trình khuyến mãi gì?',
 N'Quán tặng voucher 10% cho khách quay lại trong 30 ngày và ưu đãi sinh nhật cho khách thân thiết.',
 N'khuyến mãi,ưu đãi,voucher,giảm giá,sinh nhật', N'Chương trình', 1, 8, 11),
(N'Muốn khiếu nại hoặc góp ý thì làm thế nào?',
 N'Bạn gửi phản hồi ngay trên trang này hoặc gọi 0901 234 567. Quán tiếp nhận, phân công người xử lý và hồi âm bạn trong thời gian sớm nhất.',
 N'khiếu nại,phàn nàn,góp ý,phản hồi,than phiền', N'Khiếu nại', 1, 9, 14),
(N'Mật khẩu wifi là gì?',
 N'Wifi quán tên "PhoXanh_Guest", mật khẩu phoxanh123. Bạn có thể hỏi nhân viên nếu cần hỗ trợ.',
 N'wifi,mật khẩu wifi,internet,mạng', N'Khác', 1, 10, 3);
GO

-- 10b. QUESTIONS THE CHATBOT COULD NOT ANSWER (the manager can turn them into FAQ entries)
INSERT INTO FAQ_UNANSWERED (Question, AskedTime, CustomerAccountID, IsResolved) VALUES
(N'Quán có phòng riêng cho 50 khách không?', DATEADD(DAY, -2, CAST(GETDATE() AS DATETIME)), 2, 0),
(N'Tối mai có món tôm hùm không?',           DATEADD(DAY, -1, CAST(GETDATE() AS DATETIME)), NULL, 0);
GO

-- Clear the audit log produced while loading the sample data so AUDIT_LOG starts empty
DELETE FROM AUDIT_LOG;
DBCC CHECKIDENT ('AUDIT_LOG', RESEED, 0) WITH NO_INFOMSGS;
EXEC sp_set_session_context @key = N'EmployeeID', @value = NULL;
GO

-- Quick consistency check
IF (SELECT COUNT(*) FROM FAQ WHERE IsActive = 1) < 10
    PRINT N'WARNING: the FAQ catalogue is incomplete.';
ELSE
    PRINT N'OK: sample data loaded (Quan an Pho Xanh: customers, care, feedback, FAQ).';
GO

SELECT CustomerID, CustomerName, Phone, Source FROM CUSTOMER ORDER BY CustomerID;
GO
