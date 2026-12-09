# Yêu cầu dự án - CcmFnbWeb

## 1. Bối cảnh

`CustomerCareManagement` (repo cũ) đã chuyển đề tài sang **quản lý chăm sóc khách hàng của
"Quán ăn Phố Xanh" (TP.HCM, hư cấu)** theo `docs/tasks/m20-fnb-cham-soc/requirements.md`:

- CSDL F&B (file `01` → `11`) đã viết lại và **đã chạy sạch trên SQL Server** `.\SQLEXPRESS`.
- Phần web thì đang dở: build **FAIL 62 lỗi**, portal còn code hợp đồng, views còn sót.

Vì vậy dự án này **dựng lại ứng dụng web từ đầu** trên đúng CSDL F&B đã kiểm chứng, thay vì
sửa tiếp đống code đang lỗi. Repo cũ **không bị đụng tới** (giữ nguyên toàn bộ thay đổi chưa
commit làm bản dự phòng).

## 2. Mục tiêu

1. Ứng dụng ASP.NET Core MVC **một project**, chạy được, build sạch, chỉ còn nghiệp vụ F&B.
2. Toàn bộ nghiệp vụ nặng nằm trong CSDL (trigger, thủ tục, khung nhìn); web chỉ gọi vào.
3. Giao diện tiếng Việt mặc định, có công tắc Anh/Việt, đồng bộ phong cách `docs/design.md`
   (màu, badge, bảng, toast).
4. Bàn giao kèm tài liệu: yêu cầu, kế hoạch, thiết kế màn hình, kết quả kiểm thử trung thực.

## 3. Phạm vi chức năng (6 nhóm lõi + 2 phần phụ)

| # | Nhóm | Nội dung |
|---|---|---|
| 1 | Khách hàng | hồ sơ **khách cá nhân** (họ tên, giới tính, ngày sinh, SĐT, email, địa chỉ 2 cấp tỉnh/phường, nguồn khách), danh sách lọc/phân trang, thêm/sửa, nhập CSV, ngừng/kích hoạt chăm sóc, tìm kiếm toàn cục, thao tác hàng loạt (Manager/Sales) |
| 2 | Liên hệ | ghi nhận liên hệ (điện thoại, Zalo, email, tại chỗ), kết quả, lịch sử theo khách |
| 3 | Chăm sóc | công việc chăm sóc sinh tự động theo quy tắc (sinh nhật, sau buổi phục vụ, khảo sát, nhắc liên hệ lại), thêm tay, hoàn thành/đổi lịch/hủy, ghi kết quả, khảo sát hài lòng, điểm sức khỏe khách hàng |
| 4 | Phản hồi - khiếu nại | tiếp nhận → phân công → xác định nguyên nhân, hướng giải quyết → phản hồi khách → đóng; mỗi bước lưu người làm, thời điểm, ghi chú; hạn theo giờ làm việc; quá hạn thì leo thang |
| 5 | Báo cáo - thống kê | khách theo nguồn/giới tính/mức hoạt động; chăm sóc theo nhân viên, loại; phản hồi theo trạng thái/loại/nguyên nhân; điểm hài lòng; KPI xử lý phản hồi |
| 6 | Quản trị | nhân viên, phòng ban, tài khoản, tài khoản cổng (duyệt/từ chối/khóa), loại chăm sóc, quy tắc chăm sóc, SLA & giờ làm việc, FAQ, nhật ký, thiết lập hệ thống |

Phần phụ:

- **Cổng khách hàng:** khách tự đăng ký (quản lý duyệt), đăng nhập xem chăm sóc - phản hồi của
  mình, gửi phản hồi/đánh giá, chat với nhân viên, đổi mật khẩu.
- **Chatbot FAQ nội bộ (không gọi API ngoài):** trả lời từ bảng `FAQ` qua `sp_AskChatbot`; không
  khớp hoặc khách hỏi việc riêng thì hiện thẻ nhân viên phụ trách (tên, SĐT, email, phòng ban) +
  nút "Gặp nhân viên"; đồng thời ghi câu hỏi vào `FAQ_UNANSWERED` để quản lý bổ sung.
- **Chat trực tuyến:** hộp thư dùng chung cho nhân viên, có hạn phản hồi và cờ vi phạm.

## 4. Ngoài phạm vi

Hợp đồng, đặt tiệc/đặt bàn/đặt món, hóa đơn, thanh toán, QR, minh chứng chuyển khoản, sản phẩm -
dịch vụ, yêu cầu dịch vụ, hạng khách theo chi tiêu, POS, kho, khuyến mãi, kế toán, nhiều chi
nhánh, gửi email/SMS tự động, xuất PDF, AI/LLM ngoài.

Không thêm thư viện mới (Dapper, AutoMapper, MediatR, generic repository, UnitOfWork...) nếu
chưa được duyệt.

## 5. Người dùng và quyền

| Vai trò (`ACCOUNT.Role`) | Làm được | Trang chủ |
|---|---|---|
| **Manager** | xem và sửa mọi thứ, quản trị nhân viên/tài khoản/FAQ/cấu hình, xem nhật ký, duyệt tài khoản cổng | Dashboard |
| **Sales** | quản lý khách hàng và liên hệ, xem chăm sóc, xem báo cáo khách hàng | Dashboard |
| **Support** | ghi liên hệ, làm chăm sóc, xử lý phản hồi, chat; chỉ xem khách hàng | Dashboard |
| **Khách hàng** (portal) | xem chăm sóc - phản hồi của mình, gửi phản hồi, khảo sát, chat/chatbot, sửa hồ sơ | Cổng khách hàng |

Nguyên tắc: menu và nút ẩn theo vai trò **và** máy chủ vẫn kiểm tra quyền (`[Authorize(Roles=...)]`).
Truy cập trái quyền → `/access-denied` (403). `employeeID` và vai trò lấy từ claim, không từ form.

## 6. Bản đồ màn hình

```
/login  /register
/                          Dashboard (KPI: khách, khách mới, chăm sóc hôm nay/quá hạn,
                           phản hồi mở/quá hạn, hài lòng TB, chat chờ)
/customers                 + create | import (CSV) | {id} (tab Tổng quan, Liên hệ, Chăm sóc,
                           Phản hồi) | {id}/edit      + thao tác hàng loạt
/contacts                  Lịch sử liên hệ
/care                      Công việc chăm sóc (Hôm nay | Sắp tới | Của tôi | Tất cả) + khảo sát
/feedbacks                 Danh sách + {id} xử lý theo bước (nguyên nhân, hướng giải quyết,
                           lịch sử, hạn còn lại, leo thang)
/inbox                     Hộp thư chat dùng chung  /inbox/{id}
/reports                   Tab: Khách hàng | Chăm sóc | Phản hồi - KPI
/admin                     Nhân viên | Tài khoản | Tài khoản cổng | Loại & quy tắc chăm sóc |
                           SLA & giờ làm việc | FAQ | Nhật ký
/settings                  Thiết lập hệ thống (Manager); ngôn ngữ & giao diện cho mọi người
/search                    Tìm kiếm toàn cục (khách, phản hồi, chăm sóc)
/profile                   Hồ sơ, đổi mật khẩu
/portal                    Tổng quan | Gửi phản hồi | Chatbot + chat nhân viên | Hồ sơ
/access-denied  ·  404  ·  500
```

## 7. Ràng buộc kỹ thuật (bắt buộc)

- **.NET 10 (LTS)**, ASP.NET Core MVC, EF Core 10 **database-first** (`dotnet ef dbcontext scaffold`,
  không migrations, không `EnsureCreated`, không sửa file scaffold).
- CSDL `CcmFnbDB` trên `.\SQLEXPRESS`, đăng nhập ứng dụng `app_ccm`, **không dùng `sa`**;
  chuỗi kết nối `DefaultConnection` để trong User Secrets khi dev.
- **Không ghi** các cột do trigger sở hữu: `CUSTOMER.Tier` (đã bỏ), `FEEDBACK.ResolvedDate`,
  `AUDIT_LOG`, cột tính của `CUSTOMER_HEALTH_SNAPSHOT`.
- Đi qua thủ tục: `sp_AddCareTask`, `sp_CompleteCare`, `sp_RescheduleCare`, `sp_CancelCare`,
  `sp_AssignFeedback`, `sp_UpdateFeedbackStatus`, `sp_AddFeedbackStep`, `sp_ResolveFeedback`,
  `sp_EscalateOverdueFeedback`, `sp_SetCustomerStatus`, `sp_RegisterCustomerAccount`,
  `sp_ApproveCustomerAccount`, `sp_SetCustomerAccountStatus`, `sp_AskChatbot`, `sp_GlobalSearch`,
  `sp_SearchCustomer`... Danh sách chính xác lấy từ `schema.md`, không tự chế.
- Bảng có trigger phải `UseSqlOutputClause(false)` (CUSTOMER, FEEDBACK, CARE, CONTACT, ACCOUNT,
  EMPLOYEE, MESSAGE, CONVERSATION, CUSTOMER_ACCOUNT, CUSTOMER_SURVEY) — kiểm chứng thật một lần.
- Mỗi lần mở kết nối chạy `sp_set_session_context N'EmployeeID', <claim>` qua `DbConnectionInterceptor`.
- `sp_RunCareJobs` / `sp_RunChatJobs` / `sp_EscalateOverdueFeedback` không tự chạy: gọi lúc khởi
  động và định kỳ bằng `BackgroundService`.
- Lỗi SQL → `BusinessException` theo bảng mã lỗi trong `schema.md`; lỗi lạ ghi log, hiện thông báo
  chung, không lộ chi tiết SQL.
- Controller mỏng (quyền + `ModelState` + gọi Service); Service trả ViewModel/DTO, không trả
  `IQueryable` hay entity đang track; View không chứa truy vấn.
- UI: mỗi trang chia partial (bộ lọc, bảng, form, thẻ, tab, hộp thoại), `_Layout` chỉ là khung;
  mọi chữ hiển thị lấy từ `Resources/SharedResource*.resx` (VI + EN); ngày `dd/MM/yyyy`,
  giờ `HH:mm`; tiền (nếu còn) định dạng theo ngôn ngữ.
- Phản hồi thao tác bằng **toast** (`window.ccmToast`), không dùng banner chiếm chỗ; lỗi field
  hiện ngay cạnh field; không dùng `alert()`/`confirm()` của trình duyệt.
- Mọi form POST có anti-forgery token; không dùng `Html.Raw` với dữ liệu người dùng.
- Băm mật khẩu bằng `PasswordHasher`; không ghi mật khẩu/hash/cookie ra log hay View.
- Kiểm thử trên **SQL Server thật** (không InMemory/SQLite), DB kiểm thử riêng, ghi
  `test-results.md` trung thực.

## 8. Nguồn tái sử dụng

| Lấy từ `CustomerCareManagement` | Ghi chú |
|---|---|
| `database/01..11 + init.sh` | copy, **đổi tên DB `CustomerCareDB` → `CcmFnbDB`**, giữ nguyên nghiệp vụ đã kiểm chứng |
| `Views/Shared/_Layout, _Sidebar, _Topbar, _Pager, _Badge, _ConfirmDialog, _ListEmptyState, _LanguageSwitch, _ThemeSwitch`, `Site.css`, `site.js` | copy rồi sửa menu/nhãn theo phạm vi F&B |
| `Helpers/Utils.cs, Badges.cs, WorkConstants.cs, Navigation.cs`, `Program.cs` (khung) | copy rồi cắt phần hợp đồng/hóa đơn/sản phẩm |
| `AccountController` + `Views/Account/*` (đăng nhập, đăng ký, đăng xuất, đổi mật khẩu) | copy, giữ logic `PasswordHasher` + lockout |
| `Resources/SharedResource*.resx` | copy làm nền, **xóa khóa chết** của module đã bỏ |
| `.agents/skills/*` | copy sang dự án mới, cập nhật theo phạm vi F&B |

Viết mới hoàn toàn: Customers, Contacts, Care, Feedbacks, Reports, Admin, Inbox, Portal, Search
(Service + ViewModel + Controller + View), tests.

## 9. Tiêu chí nghiệm thu

1. `dotnet build` sạch, `dotnet test` xanh trên DB kiểm thử.
2. Chạy `01` → `11` trên `.\SQLEXPRESS` tạo `CcmFnbDB` không lỗi; dữ liệu mẫu F&B đúng số lượng
   (12 khách, 19 liên hệ, 12 care, 9 phản hồi + lịch sử, 3 tài khoản cổng, 10 FAQ + 2 chưa trả lời).
3. 3 vai trò đăng nhập được, menu đúng quyền, truy cập trái quyền ra 403.
4. Luồng demo chạy trọn: khách đăng ký → quản lý duyệt → khách gửi phản hồi → phân công → khai
   báo nguyên nhân/hướng giải quyết → phản hồi khách → đóng (lịch sử đủ bước) → công việc chăm sóc
   sinh theo quy tắc → hoàn thành + điểm hài lòng → dashboard và báo cáo cập nhật.
5. Chatbot: câu có trong FAQ trả lời đúng; câu lạ hiện thẻ nhân viên và ghi `FAQ_UNANSWERED`;
   quản lý thêm FAQ từ câu hỏi đó.
6. Không còn chuỗi "hợp đồng", "hóa đơn", "sản phẩm" trên giao diện; VI/EN chuyển được trên
   mọi trang; giao diện dùng được ở khổ điện thoại.
7. `test-results.md` ghi cả ca PASS, FAIL, BLOCKED đúng thực tế đã chạy.

## 10. Rủi ro

| Rủi ro | Cách xử lý |
|---|---|
| Đổi tên DB làm sót chỗ | Chạy `01` → `11` từ đầu và kiểm tra `USE CcmFnbDB` từng file |
| Copy UI cũ mang theo khái niệm hợp đồng | Rà chuỗi/menu bằng grep trước khi kết thúc mỗi module |
| Bỏ sót khóa resource | Script đối chiếu key dùng trong `.cshtml` với `.resx` ở M07 |
| Hai CSDL cùng tên login `app_ccm` | Login mức server dùng chung, quyền cấp riêng trong `CcmFnbDB` |
| Thời gian | Ước lượng theo module trong `plan.md`, dừng và xin duyệt nếu vượt |
