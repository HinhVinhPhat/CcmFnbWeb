# Quán ăn Phố Xanh - Customer Care (CcmFnb)

Ứng dụng ASP.NET Core MVC quản lý chăm sóc khách hàng cho một quán ăn: hồ sơ khách, liên hệ, công
việc chăm sóc sinh tự động, xử lý phản hồi/khiếu nại theo bước, báo cáo, quản trị, cổng khách hàng
kèm chatbot FAQ nội bộ.

Nghiệp vụ nặng nằm trong CSDL SQL Server (`database/*.sql`): trigger, thủ tục, khung nhìn, nhật ký.
Ứng dụng chỉ gọi vào.

## Yêu cầu môi trường

- .NET SDK 10
- SQL Server (đã kiểm chứng trên SQL Server Express `.\SQLEXPRESS`)
- `sqlcmd` (bản 15+)

## Chạy CSDL lần đầu

```powershell
cd database
# 01 xóa và tạo lại CcmFnbDB - chỉ mất dữ liệu mẫu của máy dev
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 01_CreateTables.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 02_Function_View_Proc_Trigger.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 03_SampleData.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -v APP_PASSWORD="App_Str0ng!Pass2026" -i 04_CreateAppUser.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 05_AddressData.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 06_PortalChat.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 07_CareEnhancement.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 08_CareOperations.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 09_GlobalSearch.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 10_WorkingHoursSla.sql
sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b -i 11_CustomerRegistration.sql
```

Thứ tự bắt buộc: `01` → `11`. File `04` cần biến `APP_PASSWORD` (mật khẩu đăng nhập CSDL của ứng
dụng, không chứa dấu nháy đơn).

## Cấu hình và chạy web

```powershell
cd src/CcmFnb
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=.\SQLEXPRESS;Database=CcmFnbDB;User Id=app_ccm;Password=App_Str0ng!Pass2026;TrustServerCertificate=True"
dotnet run
```

Mở http://localhost:5204 (xem `Properties/launchSettings.json`).

Đăng nhập demo (mật khẩu `123456`): `john`, `susan` (Manager); `mary`, `kevin` (Sales);
`david`, `helen`, `peter`, `linda` (Support). Chỉ dùng cho phát triển.

## Kiểm thử

```powershell
dotnet test
```

Test đơn vị chạy độc lập; test tích hợp (M07) cần SQL Server thật với CSDL kiểm thử riêng.

## Cấu trúc

```
database/              11 file SQL + init.sh (Docker)
docs/                  requirements.md, plan.md, design.md, tasks/m01..m07
src/CcmFnb/            ứng dụng MVC
tests/CcmFnb.Tests/    xUnit
.agents/skills/        hướng dẫn kỹ thuật dùng trong dự án
AGENTS.md              quy tắc làm việc
```

## Tài liệu

- `docs/requirements.md` - phạm vi, vai trò, tiêu chí nghiệm thu
- `docs/plan.md` - kế hoạch M01-M07
- `docs/design.md` - bố cục, màu, danh sách trang, quyền
- `.agents/skills/ccm-database/references/schema.md` - bảng/cột/khung nhìn/thủ tục/trigger sinh từ CSDL
