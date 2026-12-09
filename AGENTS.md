# Agent Guide - Quán ăn Phố Xanh Customer Care (CcmFnb)

## 1. Bối cảnh và tài liệu phải đọc

Nói với người dùng bằng **tiếng Việt**. Trong repo: **mã nguồn và định danh SQL là tiếng Anh, bình
luận và tài liệu là tiếng Việt, mọi chữ hiển thị và dữ liệu nghiệp vụ là tiếng Việt** (có công tắc
Anh/Việt, mặc định tiếng Việt). Đây là đồ án môn SQL Server / CSDL: ứng dụng ASP.NET Core MVC +
SQL Server, một lập trình viên, làm theo module.

Điểm cốt lõi: **CSDL giữ nghiệp vụ** (trigger, thủ tục, khung nhìn, nhật ký). Ứng dụng chỉ gọi vào,
không làm lại.

| Khi nào | Phải đọc |
|---|---|
| Bắt đầu phiên làm việc, trước khi viết yêu cầu/kế hoạch | `docs/requirements.md`, `docs/plan.md`, skill `ccm-workflow` |
| Trước khi code một module | Phần tương ứng của `docs/design.md`, `.agents/skills/ccm-database/references/schema.md` |
| Trước khi thiết kế/đổi View, layout, theme | `docs/design.md` mục 2-3 |
| Trước khi viết chữ hiển thị, khóa resource, dữ liệu mẫu | skill `ccm-language` |
| Trước khi đổi SQL hoặc đọc dữ liệu | `database/*.sql`, skill `ccm-database` |

**Phạm vi:** CRM chăm sóc khách hàng của quán ăn. **Không làm:** hợp đồng, đặt tiệc/đặt bàn/đặt món,
hóa đơn, thanh toán, QR, sản phẩm - dịch vụ, yêu cầu dịch vụ, hạng khách theo chi tiêu, POS, kho,
khuyến mãi, kế toán, nhiều chi nhánh. Các bảng `CONTRACT*`, `INVOICE`, `PAYMENT`, `PRODUCT_SERVICE`,
`SERVICE_REQUEST`, `SERVICE_TYPE`, `BANK`, `COMPANY_BANK_ACCOUNT`, `CUSTOMER_CONTACT_PERSON` **không
tồn tại** trong CSDL này.

Dự án này là bản dựng lại của `../CustomerCareManagement` trên đúng CSDL F&B đã kiểm chứng; repo cũ
giữ nguyên làm dự phòng, **không sửa** repo đó trừ khi được yêu cầu.

Khi tài liệu mâu thuẫn nhau: chỉ ra chỗ mâu thuẫn và hỏi người dùng, không tự chọn.

## 2. Kỹ năng dùng trong dự án (`.agents/skills/`)

| Skill | Dùng khi | Kết quả mong đợi |
|---|---|---|
| `ccm-database` | viết truy vấn, Service, màn hình chạm dữ liệu; hiểu bảng/khung nhìn/thủ tục/trigger/mã lỗi; chạy 11 file SQL | Dùng đúng đối tượng CSDL, không ghi cột do trigger sở hữu |
| `ccm-mvc-architecture` | dựng project, scaffold DbContext, viết controller, Service, entity, ViewModel, Program.cs; lỗi `SaveChanges` | Đúng cấu trúc thư mục, EF database-first, nhật ký ghi đúng người, lỗi SQL thành thông báo nghiệp vụ |
| `ccm-auth-security` | đăng nhập, mật khẩu, phân quyền, tài khoản, bảo mật | Cookie auth, `PasswordHasher`, `[Authorize]` đúng vai trò, chống CSRF/XSS |
| `ccm-web-ui` | tạo/sửa `.cshtml`, `_Layout`, `site.css`, port trang | UI Razor khớp `design.md`, menu theo vai trò, form khớp ràng buộc CSDL |
| `ccm-language` | viết/đổi chữ hiển thị, khóa resource, dữ liệu mẫu, công tắc ngôn ngữ | Tiếng Việt trên màn hình và trong dữ liệu, tiếng Anh trong code, hai file `.resx` luôn song hành |
| `ccm-docker-deploy` | Docker, compose, `database/init.sh`, chạy máy khác | Khởi động lại không mất dữ liệu, app không dùng `sa` |
| `ccm-workflow` | bắt đầu module lớn, lập kế hoạch, kiểm thử, báo lỗi, báo cáo | Yêu cầu + kế hoạch được duyệt, kiểm thử trên SQL Server thật, `test-results.md` trung thực |

## 3. Quy trình module

- Chia thành M01-M07 theo `docs/plan.md`. Làm lần lượt từng module.
- Viết `requirements.md` + `plan.md` trong `docs/tasks/mXX-<slug>/` và **được duyệt một lần** trước
  khi code. Chưa duyệt thì chưa code. (M01 đã duyệt ở `docs/requirements.md` + `docs/plan.md`.)
- Kiểm thử sau khi code xong, trên **SQL Server thật** (không InMemory/SQLite), lưu
  `test-results.md`. Ghi FAIL trung thực, không tick ca chưa chạy, không sửa mã trong lúc chạy test.
- Ghi lỗi vào `bug-report.md`; người dùng duyệt cả lô rồi mới sửa và chạy lại ca bị ảnh hưởng.
- Việc ngoài phạm vi hoặc thay đổi nghiệp vụ: dừng và xin duyệt.
- Việc nhỏ, rõ ràng (sửa lỗi chính tả, đổi màu, sửa một dòng) không cần toàn bộ quy trình.

## 4. Kiến trúc và quy tắc code

```
src/CcmFnb/
  Controllers/     controller mỏng
  Helpers/         Utils.cs, WorkConstants.cs, Badges.cs, Navigation.cs...
  Models/EF/       ApplicationDbContext (scaffold) + ApplicationDbContext.Custom.cs (tùy biến)
  Models/Entities/ entity và view do scaffold sinh
  Models/ViewModels/
  Services/        IxxxService + xxxService
  Views/           Razor, Shared/_Layout.cshtml
  wwwroot/
tests/CcmFnb.Tests/ xUnit
```

- URL theo sitemap `docs/design.md` mục 4, dùng attribute routing.
- **Controller**: nhận request, kiểm tra quyền và `ModelState`, gọi Service, trả View/Redirect.
  Không SQL, không quy tắc nghiệp vụ.
- **Service**: dùng `ApplicationDbContext`, gọi khung nhìn/thủ tục, chuẩn hóa dữ liệu, dịch lỗi SQL
  thành `BusinessException` mang **khóa resource**. Không trả `IQueryable` hay entity đang track.
- **View**: chỉ hiển thị, không truy vấn, không logic nghiệp vụ.
- EF Core **database-first**: scaffold bằng `dotnet ef dbcontext scaffold`; **không migrations, không
  `EnsureCreated`**. Không sửa file scaffold; tùy biến trong `ApplicationDbContext.Custom.cs` và
  partial class.
- Không tự thêm: generic repository, UnitOfWork, interface rỗng, scaffold cho module chưa làm, Dapper,
  AutoMapper, MediatR, API server riêng. Thêm thư viện phải xin duyệt.
- .NET 10 (LTS), EF Core 10. Cấu hình bằng User Secrets (dev) hoặc biến môi trường; chuỗi kết nối tên
  `DefaultConnection`, đăng nhập `app_ccm`, **không bao giờ `sa`**.
- Kiểu dữ liệu: DATE là `DateOnly`, DATETIME là `DateTime`, SĐT là chuỗi, ô tùy chọn để trống thì
  `NULL`.
- Truy vấn async, luôn tham số hóa, không nối chuỗi dữ liệu người dùng vào SQL. Danh sách giá trị hợp
  lệ (vai trò, trạng thái, loại) nằm trong `Helpers/WorkConstants.cs`, khớp CHECK constraint.
- Băm mật khẩu bằng `PasswordHasher`; không ghi mật khẩu/hash/cookie ra log hay View.
- Kiểm tra quyền bằng `[Authorize(Roles = ...)]`, không chỉ ẩn nút. `employeeID` và vai trò lấy từ
  claim, không từ form.

## 5. SQL và bất biến nghiệp vụ

11 file `database/` chạy theo thứ tự `01` → `11`; file `01` **xóa và tạo lại** `CcmFnbDB`; file
`04`, `05`, `11` chạy lại an toàn. Đọc `ccm-database` và `schema.md` trước khi động vào dữ liệu.

- **Không ghi** các cột do trigger/CSDL sở hữu: `FEEDBACK.ResolvedDate`, `AUDIT_LOG`, cột tính của
  `CUSTOMER_HEALTH_SNAPSHOT`.
- Công việc chăm sóc chỉ qua `sp_AddCareTask`, `sp_CompleteCare`, `sp_RescheduleCare`,
  `sp_CancelCare`; khảo sát qua `sp_SubmitSurvey`.
- Phản hồi chỉ qua `sp_AssignFeedback`, `sp_UpdateFeedbackStatus`, `sp_AddFeedbackStep`,
  `sp_ResolveFeedback`, `sp_EscalateOverdueFeedback`.
- Ngừng/kích hoạt khách qua `sp_SetCustomerStatus`; **không xóa cứng** khách.
- Cổng khách: `sp_RegisterCustomerAccount`, `sp_ApproveCustomerAccount`, `sp_SetCustomerAccountStatus`,
  `sp_AskChatbot`, `sp_SendCustomerMessage`, `sp_SendStaffMessage`.
- Danh sách, dashboard, báo cáo đọc từ `vw_*` / `sp_*`; không viết lại JOIN có sẵn.
- **Bảng có trigger và EF Core**: bật `UseSqlOutputClause(false)` cho CUSTOMER, FEEDBACK, CARE,
  CONTACT, CUSTOMER_SURVEY, EMPLOYEE, ACCOUNT, CUSTOMER_ACCOUNT, MESSAGE (đã khai báo trong
  `ApplicationDbContext.Custom.cs`) và thử thật một lần.
- **Nhật ký**: mỗi lần EF mở kết nối phải chạy `sp_set_session_context N'EmployeeID', <claim>` qua
  `DbConnectionInterceptor`, nếu không `AUDIT_LOG` ghi NULL.
- `sp_RunCareJobs`, `sp_RunChatJobs`, `sp_EscalateOverdueFeedback` không tự chạy: gọi lúc khởi động
  và định kỳ bằng `BackgroundService`.
- Lỗi 547 / 2601 / 2627 / 500xx: dịch theo bảng mã trong `schema.md`; lỗi lạ ghi log, hiện thông báo
  chung, không lộ chi tiết SQL.
- Không thêm hoàn tiền, thanh toán online, nhiều chi nhánh hay tính năng ngoài `docs/requirements.md`.

## 6. UI và UX bắt buộc

- Razor theo `docs/design.md` (Tailwind, Font Awesome, font Be Vietnam Pro, màu qua biến CSS trong
  `site.css`, không đặt màu trực tiếp trong trang).
- **Chia mỗi trang thành các partial**: file `.cshtml` của trang chỉ có phần đầu và các lời gọi
  `<partial>`; bộ lọc, bảng, form, thẻ, tab, hộp thoại là partial riêng. `_Layout` chỉ là khung.
- **Tiếng Việt mặc định, tiếng Anh là ngôn ngữ thứ hai.** Mọi chữ hiển thị lấy từ khóa resource
  trong `Resources/SharedResource*.resx`, không gõ thẳng vào trang; giá trị mã trong CSDL hiện qua
  helper nhãn. Ngày `dd/MM/yyyy`, giờ `HH:mm`; điểm số theo định dạng ngôn ngữ.
- `@Model.X` tự HTML-encode; **không dùng `Html.Raw` với dữ liệu người dùng**. Mọi form POST có
  anti-forgery token.
- Xử lý riêng các trạng thái: đang tải, rỗng, lỗi nghiệp vụ, thành công. Lỗi nghiệp vụ giữ dữ liệu
  đã nhập và hiện cạnh đúng ô. Không hiện tổng 0 giả khi CSDL lỗi.
- Phản hồi hành động bằng **toast** (`window.ccmToast` với `ok`/`err`/`info`) hoặc alert đầu nội
  dung khi cần đọc lâu; không dùng banner chiếm chỗ, không dùng `alert()`/`confirm()` của trình duyệt
  (xác nhận dùng `_ConfirmDialog`).
- Trạng thái dùng chữ hoặc icon kèm màu, không chỉ màu. Hành động nguy hiểm phải xác nhận.
- Form khớp ràng buộc CSDL: khách cá nhân bắt buộc họ tên, giới tính, ngày sinh; ít nhất SĐT hoặc
  email; điểm hài lòng chỉ hiện khi loại chăm sóc là khảo sát.
- Responsive tới cỡ điện thoại. Chi tiết trong `ccm-web-ui`.

## 7. Git và báo cáo bàn giao

Chạy `git rev-parse --show-toplevel` trước mọi thao tác Git. Không commit `.env`, mật khẩu, User
Secrets, `bin/`, `obj/` hay bản sao dữ liệu thật. Không reset/clean thay đổi của người dùng. Chỉ
commit khi được yêu cầu, mỗi tính năng một commit, thông điệp rõ ràng.

Bàn giao ngắn gọn: đã làm gì, đường dẫn chính, kết quả kiểm thử **thực sự đã chạy**, mục
BLOCKED/NOT RUN, bước đang chờ duyệt. Không đánh dấu module xong chỉ vì đã viết code hay tài liệu.

## Tài khoản demo

Mật khẩu `123456`: `john`, `susan` (Manager), `mary`, `kevin` (Sales), `david`, `helen`, `peter`,
`linda` (Support). Tài khoản cổng (sẽ dùng ở M06): `abc`, `emily` đã duyệt, `olivia` chờ duyệt.
Chỉ dùng cho phát triển.
