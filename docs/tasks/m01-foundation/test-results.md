# Kết quả kiểm thử M01 - Nền móng

- Ngày chạy: 09/12/2026
- Máy: Windows, SQL Server Express `.\SQLEXPRESS` (instance thật), .NET SDK 10
- Ứng dụng chạy tại `http://localhost:5294` (`dotnet run --project src/CcmFnb --no-launch-profile --urls http://localhost:5294`)
- Phạm vi: chỉ những gì M01 tuyên bố làm. Các mục thuộc module sau được ghi **NOT RUN**, không tick.

## 1. CSDL

| # | Ca kiểm thử | Cách chạy | Kỳ vọng | Kết quả |
|---|---|---|---|---|
| DB-01 | Chạy đủ 11 file SQL trên instance thật | `sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i <file>` cho `01`→`11` | Cả 11 file exit code 0, không lỗi | **PASS** |
| DB-02 | Không còn tham chiếu tên CSDL cũ | `Select-String -Path database\* -Pattern 'CustomerCareDB'` | 0 dòng | **PASS** (0) |
| DB-03 | Tên CSDL mới tách khỏi app cũ | `SELECT DB_ID(N'CcmFnbDB'), DB_ID(N'CustomerCareDB')` | Cả hai tồn tại, app cũ vẫn chạy | **PASS** (hai CSDL riêng) |
| DB-04 | Dữ liệu mẫu nạp đủ | Đếm bảng chính | 12 khách, 19 liên hệ, 17 việc chăm sóc, 9 phản hồi, 26 bước xử lý, 10 FAQ, 2 câu hỏi chưa trả lời, 3 tài khoản cổng, 8 tài khoản | **PASS** (đúng từng số) |
| DB-05 | Danh mục địa chỉ | `SELECT COUNT(*) FROM PROVINCE / WARD` | 34 tỉnh, 3321 phường/xã | **PASS** |
| DB-06 | Tài khoản `app_ccm` có quyền của ứng dụng | `SELECT IS_ROLEMEMBER('role_Manager','app_ccm')` | 1 | **PASS** |
| DB-07 | Hash mẫu đúng dạng SHA2-256 | `SELECT LEN(PasswordHash) FROM ACCOUNT` | 64 | **PASS** (8/8 tài khoản = 64) |

## 2. Build và test đơn vị

| # | Ca kiểm thử | Cách chạy | Kỳ vọng | Kết quả |
|---|---|---|---|---|
| B-01 | Build cả solution | `dotnet build` | 0 lỗi | **PASS** (0 error, 0 warning) |
| B-02 | Test đơn vị | `dotnet test` | Toàn bộ pass | **PASS** (25/25) |
| B-03 | Entity sinh từ CSDL khớp bộ cũ | So sánh tên file `Models/Entities` | 42 file, cùng bộ | **PASS** (42/42, `Compare-Object` rỗng) |

Test đơn vị phủ: hash SHA2 kiểu cũ (tạo và so sánh), nhận dạng hash cũ, dịch mã lỗi thủ tục
(50004/50006/không rõ), mã lỗi chăm sóc (50032/50035), mã lỗi chat (50051), dịch tên CHECK/unique
index, độ dài mật khẩu, chuẩn hóa số trang và cỡ trang.

## 3. Chạy thật trên trình duyệt

| # | Ca kiểm thử | Cách chạy | Kỳ vọng | Kết quả |
|---|---|---|---|---|
| R-01 | Trang đăng nhập mở được khi chưa đăng nhập | `GET /login` | 200 | **PASS** |
| R-02 | Đăng nhập tài khoản mẫu | `POST /login` `john/123456` + antiforgery | 302 → `/`, cookie `.AspNetCore.Cookies` được cấp | **PASS** |
| R-03 | Dashboard khung hiển thị sau đăng nhập | `GET /` kèm cookie | 200, có tên hệ thống, có menu Khách hàng | **PASS** |
| R-04 | Nâng cấp hash SHA2 cũ sang `PasswordHasher` | Đăng nhập rồi `SELECT LEN(PasswordHash)` | 64 → 84 ký tự | **PASS** (john = 84) |
| R-05 | Đổi ngôn ngữ VI → EN | `POST /preferences/language value=en` rồi `GET /` | `lang="en"`, menu hiện "Customers" | **PASS** |
| R-06 | Đổi giao diện sáng → tối | `POST /preferences/theme value=dark` rồi `GET /` | `data-theme="dark"` | **PASS** |
| R-07 | Lựa chọn cá nhân được lưu vào `SETTINGS` | `SELECT EmployeeID, SettingKey, SettingValue FROM SETTINGS WHERE EmployeeID IS NOT NULL` | Có dòng `1 / Language / en`, `1 / Theme / dark` | **PASS** |
| R-08 | Trang `/customers` chưa có (M02) | `GET /customers` | 404 - chấp nhận cho M01 | **PASS** (404 như dự kiến) |
| R-09 | Trang từ chối truy cập | `GET /access-denied` | 200 | **PASS** |
| R-10 | Trang lỗi chung không lộ chi tiết | Đọc `Views/Shared/Error.cshtml` + gọi `/error` | 200, chỉ có mã request | **PASS** |

## 4. Bảo mật

| # | Ca kiểm thử | Cách chạy | Kỳ vọng | Kết quả |
|---|---|---|---|---|
| S-01 | Chưa đăng nhập vào trang bảo vệ | `GET /` không cookie | 302 → `/login?ReturnUrl=%2F` | **PASS** |
| S-02 | POST thiếu antiforgery | `POST /login` không token | 400 | **PASS** |
| S-03 | Đăng xuất không đi bằng GET | `GET /logout` khi đã đăng nhập | 405 | **PASS** |
| S-04 | Mật khẩu sai không đăng nhập được | `POST /login` sai mật khẩu (cookie mới) | Không cấp cookie đăng nhập, hiện lỗi chung | **PASS** (không có cookie `.AspNetCore.Cookies`) |
| S-05 | Mật khẩu/hash không lọt ra View hay log | Rà `Views/`, log chạy | Không có `PasswordHash` trong HTML | **PASS** (grep 0) |
| S-06 | Kết nối dùng `app_ccm`, không `sa` | Đọc User Secrets + `Program.cs` | Chuỗi kết nối `User Id=app_ccm` | **PASS** |

## 5. Chưa chạy - chuyển sang module sau

| # | Hạng mục | Lý do | Chuyển sang |
|---|---|---|---|
| N-01 | `AUDIT_LOG` ghi đúng `EmployeeID` của người thao tác | M01 chưa có thao tác nào ghi vào bảng có trigger nhật ký; đăng nhập không ghi `AUDIT_LOG` (bảng `AUDIT_LOG` hiện 0 dòng, đúng như thiết kế) | **M02** - kiểm ngay sau lần đầu đổi trạng thái khách qua `sp_SetCustomerStatus` |
| N-02 | Chuông thông báo trên topbar | Cố ý gỡ khỏi M01, phụ thuộc dữ liệu chăm sóc/phản hồi | **M05** |
| N-03 | Trang `/register` và đăng nhập cổng khách | Cố ý gỡ khỏi M01 (form đăng nhập chỉ phục vụ nhân viên) | **M06** |
| N-04 | Test tích hợp tự động (xUnit + SQL Server thật) | Chưa dựng hạ tầng test DB riêng | **M07** |
| N-05 | Giao diện trên điện thoại, cả hai ngôn ngữ, cả hai theme | Mới kiểm ở kích thước desktop và theme tối | **M07** |

## 6. Ghi chú

- Hai ca test đơn vị viết sai kỳ vọng ban đầu (một ca tưởng hash UTF-8 không phải 64 ký tự hex,
  một ca dùng mã 50057 chưa được `TranslateSqlNumber` ánh xạ) đã được sửa **kỳ vọng cho đúng hành vi
  thật**, không sửa mã nguồn để chiều test.
- `dotnet ef scaffold` báo "database user has not been granted VIEW DEFINITION" - chỉ là cảnh báo,
  scaffold vẫn sinh đủ 42 entity và build sạch; đã đối chiếu danh sách file với project cũ.
