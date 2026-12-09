# Báo cáo M01 - Nền móng

- Ngày: 09/12/2026
- Trạng thái: **hoàn thành phần M01 đã cam kết** (2 hạng mục chuyển sang module sau, xem mục 5)
- Kết quả kiểm thử: `docs/tasks/m01-foundation/test-results.md` (26 PASS, 5 NOT RUN có lý do)

## 1. Đã làm

### Dự án và CSDL
- `CcmFnb.slnx` + `src/CcmFnb` (ASP.NET Core MVC, net10.0) + `tests/CcmFnb.Tests` (xUnit) tại
  `C:\Users\V.Phat\source\repos\HinhVinhPhat\CcmFnbWeb` - **thư mục riêng**, không chạm repo cũ.
- 11 file SQL + `init.sh` chép sang, đổi tên CSDL `CustomerCareDB` → `CcmFnbDB` (0 tham chiếu còn
  sót). Chạy đủ 11 file trên `.\SQLEXPRESS`; `CustomerCareDB` của app cũ vẫn nguyên và chạy song song.
- EF Core database-first: scaffold 42 entity/khung nhìn, **không sửa file scaffold**. Toàn bộ tùy biến
  nằm trong `Models/EF/ApplicationDbContext.Custom.cs`: chuỗi kết nối dự phòng và
  `UseSqlOutputClause(false)` cho 10 bảng có trigger (CUSTOMER, FEEDBACK, CARE, CONTACT,
  CUSTOMER_SURVEY, EMPLOYEE, ACCOUNT, CUSTOMER_ACCOUNT, MESSAGE - bảng còn lại xem file).

### Hạ tầng ứng dụng
- `Program.cs`: DbContext + `SessionContextInterceptor` (đặt `SESSION_CONTEXT EmployeeID` mỗi kết nối),
  cookie authentication (`/login`, `/access-denied`, 8 giờ, sliding), policy mặc định = nhân viên,
  policy `SignedIn` cho đăng xuất, `AutoValidateAntiforgeryToken` toàn cục, localization VI mặc định +
  EN, `SystemDefaultCultureProvider` đọc từ CSDL, rate limit 10 lần/5 phút cho POST `/login`,
  `/health` cho Docker, `UseSqlOutputClause` đã bật.
- Dùng lại (đã sửa namespace, đã cắt phần ngoài phạm vi): `Helpers/Utils.cs`, `WorkConstants.cs`,
  `Badges.cs`, `Navigation.cs`, `ModelStateLocalizationFilter.cs`, `PasswordRules.cs`, `ListQuery.cs`,
  `Services/{Account,Setting,Profile}Service`, `Resources/SharedResource(.en).resx`,
  `wwwroot/css/site.css`, `wwwroot/js/site.js`, `_Layout/_Sidebar/_Topbar/_LanguageSwitch/_ThemeSwitch/
  _ConfirmDialog/_Pager/_Badge/_ActionMessage/_ListEmptyState/_HeadAssets`, `Views/Account/Login`,
  `Views/Profile/*`, `Views/Home/AccessDenied`, `Views/Shared/Error`.
- Viết mới: `AccountController` (chỉ nhân viên: login/logout, nạp ngôn ngữ + theme từ
  `vw_EffectiveSettings` ngay sau khi đăng nhập), `HomeController` (dashboard khung + 403 + 500),
  `Views/Home/Index` (thẻ "đang hoàn thiện" thay vì số 0 giả).

### Tài liệu và kỹ năng
- `docs/requirements.md`, `docs/plan.md` (M01-M07) - đã được duyệt.
- `docs/design.md` **viết lại cho F&B**: bỏ hợp đồng/hóa đơn/sản phẩm/doanh thu/hạng khách; thêm
  chăm sóc - khảo sát, phản hồi theo bước `FEEDBACK_HISTORY.Step`, hộp thư chat, chatbot FAQ, cổng
  khách hàng, giờ làm việc/SLA; bảng quyền, menu theo vai trò, bản đồ trang, chi tiết từng trang kèm
  nguồn dữ liệu.
- `AGENTS.md` và `README.md` viết lại theo dự án mới (phạm vi, 11 file SQL, tài khoản demo).
- `.agents/skills/*`: chép 7 skill, đổi `CcmWeb`→`CcmFnb`, `CustomerCareDB`→`CcmFnbDB`; sửa
  `ccm-database` (11 file, dữ liệu mẫu F&B), `ccm-mvc-architecture` (bảng trigger + đường ghi đúng
  cho chăm sóc/phản hồi/chat/cổng, bỏ contract), `ccm-docker-deploy` (11 file).
- `references/schema.md` **sinh lại từ CSDL đang chạy**: 196 cột bảng, 189 cột khung nhìn, 30 thủ tục
  kèm tham số, 14 trigger, 62 ràng buộc CHECK, 18 unique index, kèm phần quy tắc nghiệp vụ viết tay.

## 2. Đường dẫn chính

| Nội dung | Đường dẫn |
|---|---|
| Solution | `CcmFnbWeb/CcmFnb.slnx` |
| Ứng dụng | `CcmFnbWeb/src/CcmFnb/` |
| CSDL | `CcmFnbWeb/database/01..11 + init.sh` |
| Cấu hình DI, auth, localization | `src/CcmFnb/Program.cs` |
| Tùy biến EF | `src/CcmFnb/Models/EF/ApplicationDbContext.Custom.cs` |
| Hằng số nghiệp vụ | `src/CcmFnb/Helpers/WorkConstants.cs` |
| Tài liệu module | `docs/tasks/m01-foundation/` |

## 3. Cách chạy

```powershell
cd C:\Users\V.Phat\source\repos\HinhVinhPhat\CcmFnbWeb
dotnet build
dotnet test
dotnet run --project src/CcmFnb      # http://localhost:5204
```

Đăng nhập: `john` / `123456` (Manager), `mary` (Sales), `david` (Support). Chuỗi kết nối đã đặt trong
User Secrets của project (`app_ccm`, không `sa`).

## 4. Kết quả kiểm thử thực sự đã chạy

- Build: **0 error, 0 warning**. Test đơn vị: **25/25 pass**.
- CSDL: 11/11 file chạy sạch; số dòng dữ liệu mẫu khớp tài liệu (12 khách / 19 liên hệ / 17 chăm sóc
  / 9 phản hồi / 26 bước / 10 FAQ / 3 tài khoản cổng / 34 tỉnh / 3321 phường).
- Trình duyệt thật: đăng nhập `john/123456` → 302 về `/`; hash nâng từ 64 lên 84 ký tự; đổi VI↔EN và
  sáng↔tối có hiệu lực và được lưu vào `SETTINGS` cho EmployeeID 1.
- Bảo mật: ẩn danh vào `/` bị chặn về `/login?ReturnUrl=%2F`; POST thiếu antiforgery → 400; `GET
  /logout` → 405; sai mật khẩu → 200 hiện lỗi chung, **không** cấp cookie đăng nhập.

## 5. BLOCKED / NOT RUN

| Hạng mục | Tình trạng | Xử lý |
|---|---|---|
| `AUDIT_LOG` ghi đúng `EmployeeID` | **NOT RUN** - M01 chưa có thao tác ghi vào bảng có nhật ký (đăng nhập không ghi log; `AUDIT_LOG` = 0 dòng là đúng thiết kế) | Kiểm ngay ở **M02**, lần đầu đổi trạng thái khách qua `sp_SetCustomerStatus` |
| Chuông thông báo topbar | Cố ý gỡ khỏi M01 | Khôi phục ở **M05** |
| `/register`, đăng nhập cổng khách | Cố ý gỡ khỏi M01 | Làm ở **M06** |
| Test tích hợp trên SQL Server thật | Chưa có hạ tầng test DB riêng | **M07** |
| Responsive điện thoại, kiểm cả 2 theme × 2 ngôn ngữ | Chưa chạy | **M07** |

Không có hạng mục nào đang bị chặn kỹ thuật.

## 6. Ghi chú kỹ thuật cho module sau

- `dotnet ef scaffold` cảnh báo thiếu quyền `VIEW DEFINITION` của `app_ccm` - chỉ là cảnh báo, model
  sinh đủ. Nếu sau này cần scaffold lại sạch cảnh báo thì cấp quyền đó cho `app_ccm` trong file 04.
- Web app chạy **không có HTTPS** trong dev (`--no-https`, cổng 5204); `Security:RedirectToHttps` để
  `false` khi chạy Docker.
- `Views/Shared/_Topbar.cshtml` đã bỏ `NotificationBell`, `Views/Account/Login.cshtml` đã bỏ link
  đăng ký và tài khoản cổng - có ghi chú trong file để khôi phục đúng module.

## 7. Bước chờ duyệt

**Xin duyệt bắt đầu M02 - Khách hàng, liên hệ, tìm kiếm, thông báo** theo `docs/plan.md` (9 việc:
`CustomerService` + danh sách/chi tiết/form, ngừng-kích hoạt qua `sp_SetCustomerStatus`, nhập CSV,
`ContactService` + `/contacts`, `SearchService` + `/search` qua `sp_GlobalSearch`, chuông thông báo).
