# Kế hoạch thực hiện - CcmFnbWeb

Nguyên tắc: **CSDL → EF → Service → Controller/View → dữ liệu mẫu → test**. Mỗi bước build chạy
được mới sang bước sau. Làm theo module M01 → M07, hết module ghi `report.md` trong
`docs/tasks/mXX-<slug>/`.

Bố cục dự án mới:

```
CcmFnbWeb/
  CcmFnb.slnx
  database/                 11 file SQL + init.sh (đã đổi tên CcmFnbDB)
  docs/
    requirements.md  plan.md  design.md  tasks/m01..m07/
  src/CcmFnb/
    Controllers/ Helpers/ Models/{EF,Entities,ViewModels}/ Services/ Views/ wwwroot/ Resources/
  tests/CcmFnb.Tests/
  .agents/skills/           copy 7 skill, đã sửa theo phạm vi F&B
  AGENTS.md  README.md  docker-compose.yml  .env.example
```

---

## M01 - Nền móng (dựng khung chạy được)

**Mục tiêu:** có project build sạch, kết nối `CcmFnbDB`, đăng nhập được bằng tài khoản mẫu, có
khung giao diện + đổi ngôn ngữ.

| # | Việc | Ghi chú |
|---|---|---|
| 1 | Tạo `CcmFnb.slnx`, `src/CcmFnb` (.NET 10 MVC), `tests/CcmFnb.Tests` | theo cấu trúc ở trên |
| 2 | Copy `database/01..11 + init.sh`, thay `CustomerCareDB` → `CcmFnbDB` | kiểm tra `USE` từng file |
| 3 | Chạy `01`→`11` trên `.\SQLEXPRESS` (`sqlcmd -S '.\SQLEXPRESS' -E -I -f 65001 -b`) | app cũ dùng `CustomerCareDB` vẫn chạy song song |
| 4 | Scaffold EF từ `CcmFnbDB`; `ApplicationDbContext.Custom.cs`: `UseSqlOutputClause(false)`, bỏ DbSet trùng | không sửa file scaffold |
| 5 | `Program.cs`: cookie auth, localization (VI mặc định, EN), antiforgery, DI service, `DbConnectionInterceptor` set `SESSION_CONTEXT EmployeeID`, `UseSqlOutputClause` | copy khung từ repo cũ rồi cắt |
| 6 | Copy `AccountController` + `Views/Account/*` (login, logout, register, đổi mật khẩu), `Site.css`, `site.js`, `_Layout/_Sidebar/_Topbar/_LanguageSwitch/_ThemeSwitch/_ConfirmDialog/_Toast`, `Helpers/Utils.cs, WorkConstants.cs, Navigation.cs, Badges.cs` | cắt phần hợp đồng/hóa đơn/sản phẩm |
| 7 | `Resources/SharedResource*.resx` copy nền + xóa khóa chết | đối chiếu bằng grep |
| 8 | Trang `Home/Index` tạm + `Error/404/500/access-denied` | |
| 9 | `docs/design.md` viết lại theo phạm vi F&B (bỏ mục hợp đồng/hóa đơn/sản phẩm/doanh thu; thêm FAQ, xử lý khiếu nại) | |
| 10 | `AGENTS.md`, `README.md`, `.agents/skills/*` cập nhật | |

**Nghiệm thu M01:** `dotnet build` 0 lỗi; đăng nhập `john/123456` vào dashboard khung; vào
`/customers` chưa có → 404 chấp nhận; đổi VI/EN và sáng/tối được; audit log ghi đúng `EmployeeID`.

---

## M02 - Khách hàng, liên hệ, tìm kiếm

| # | Việc |
|---|---|
| 1 | `CustomerService` + `CustomerListViewModel/DetailViewModel/FormViewModel`: danh sách lọc (từ khóa, nguồn, trạng thái, giới tính), sắp xếp, phân trang; đọc `sp_SearchCustomer` / `vw_CustomerOverview` |
| 2 | Trang `/customers` (bộ lọc, bảng, pager, empty state, thao tác hàng loạt cho Manager/Sales) |
| 3 | `/customers/create`, `/{id}/edit` — form theo ràng buộc DB (bắt buộc họ tên, giới tính, ngày sinh, ít nhất 1 trong SĐT/email; địa chỉ tỉnh/phường 2 cấp) |
| 4 | `/customers/{id}` + tab Tổng quan, Liên hệ, Chăm sóc, Phản hồi (partial) |
| 5 | Ngừng/kích hoạt chăm sóc qua `sp_SetCustomerStatus` + hộp thoại xác nhận |
| 6 | Nhập CSV: mẫu tải về, kiểm tra từng dòng, báo lỗi theo dòng, xem trước rồi mới ghi |
| 7 | `ContactService` + `/contacts`: ghi liên hệ, lọc theo khách/loại/kết quả/thời gian |
| 8 | `SearchService` + `/search` qua `sp_GlobalSearch` (Khách / Chăm sóc / Phản hồi) |
| 9 | Thông báo (chuông): việc chăm sóc hôm nay/quá hạn, phản hồi quá hạn |

**Nghiệm thu:** lọc + phân trang đúng; tạo/sửa khách lưu được, lỗi 50005/547 hiện thông báo đúng;
CSV 20 dòng có 2 dòng sai báo đúng 2 dòng; tìm kiếm ra 3 nhóm kết quả.

---

## M03 - Chăm sóc và khảo sát

| # | Việc |
|---|---|
| 1 | `CareService`: danh sách theo tab (Hôm nay / Sắp tới / Của tôi / Tất cả), lọc loại + nhân viên + trạng thái; đọc `vw_CareSchedule`, `vw_MyCareTasks`, `vw_CareAlerts` |
| 2 | Thêm việc tay (`sp_AddCareTask`), hoàn thành (`sp_CompleteCare`), đổi lịch (`sp_RescheduleCare`), hủy (`sp_CancelCare`) — kèm ghi chú, kết quả, điểm hài lòng |
| 3 | Sinh việc tự động: gọi `sp_GenerateCareTasks` + `sp_RunCareJobs` lúc khởi động và theo `BackgroundService` hằng ngày; hiển thị việc vừa sinh |
| 4 | Khảo sát: `sp_SubmitSurvey`, trang khảo sát hài lòng (điểm 1-5, nhận xét), danh sách chờ khảo sát `vw_PendingSurvey` |
| 5 | Điểm sức khỏe khách: đọc `vw_CustomerHealth` + `vw_CustomerHealthTrend`, thẻ điểm và xu hướng trong tab Chăm sóc và dashboard |
| 6 | Cấu hình chăm sóc (Manager): `/admin/care-types` (loại chăm sóc), `/admin/care-rules` (quy tắc: sinh nhật, sau buổi phục vụ, khảo sát, nhắc liên hệ lại) |

**Nghiệm thu:** hoàn thành việc → care log + điểm sức khỏe đổi; đổi lịch/hủy đúng trạng thái;
sinh nhật hôm nay sinh đúng việc; khảo sát điểm thấp sinh cảnh báo (trigger `trg_Survey_LowScore`).

---

## M04 - Phản hồi / khiếu nại

| # | Việc |
|---|---|
| 1 | `FeedbackService` + `/feedbacks`: danh sách lọc trạng thái/loại/kênh/nguyên nhân/quá hạn/nhân viên; đọc `vw_OpenFeedback`, `vw_FeedbackSla` |
| 2 | Trang `/feedbacks/{id}`: thông tin khách, nội dung, hạn xử lý + thời gian còn lại, cảnh báo quá hạn |
| 3 | Luồng bước: Tiếp nhận → Phân công (`sp_AssignFeedback`) → Khai báo nguyên nhân + hướng giải quyết (`sp_ResolveFeedback` / `sp_AddFeedbackStep`) → Đã phản hồi khách → Đóng (`sp_UpdateFeedbackStatus`) |
| 4 | Lịch sử xử lý theo `Step`, người làm, thời điểm, ghi chú (partial dòng thời gian) |
| 5 | Leo thang: gọi `sp_EscalateOverdueFeedback`, hiện mức leo thang + thông báo cho quản lý |
| 6 | Khách gửi phản hồi từ portal (M06) hiện ngay trong danh sách; bảng điều khiển có thẻ phản hồi mở/quá hạn |

**Nghiệm thu:** chạy trọn một ca từ tiếp nhận đến đóng, lịch sử đủ 5 bước; ca quá hạn đổi mức
leo thang; không sửa được phản hồi đã đóng (lỗi nghiệp vụ hiện toast đúng).

---

## M05 - Dashboard, báo cáo, hộp thư chat

| # | Việc |
|---|---|
| 1 | `DashboardService` + `/`: đọc `sp_DashboardSummary` (khách, khách mới, việc hôm nay/quá hạn, phản hồi mở/quá hạn, hài lòng TB, chat chờ), biểu đồ đơn giản (donut/cột) |
| 2 | `/reports` 3 tab: Khách hàng (nguồn, giới tính, mức hoạt động), Chăm sóc (`sp_MonthlyCareStats`, theo nhân viên/loại), Phản hồi + KPI (`sp_CareKpiReport`, `vw_SatisfactionScores`) |
| 3 | Biểu đồ dùng partial chung; trạng thái rỗng/lỗi riêng, không hiện số 0 giả |
| 4 | `/inbox` + `/inbox/{id}`: `vw_ConversationInbox`, nhận hội thoại (`sp_AssignConversation`), trả lời (`sp_SendStaffMessage`), đóng (`sp_CloseConversation`), cờ vi phạm hạn phản hồi |
| 5 | `BackgroundService` gọi `sp_RunChatJobs` để tính vi phạm |

**Nghiệm thu:** số trên dashboard khớp truy vấn trực tiếp CSDL; 3 tab báo cáo có dữ liệu, lọc
theo tháng chạy; chat nhận/trả lời/đóng được, hội thoại quá hạn hiện cờ.

---

## M06 - Cổng khách hàng + chatbot

| # | Việc |
|---|---|
| 1 | `/register` + `/login` cho khách: `sp_RegisterCustomerAccount` (chờ duyệt), thông báo "đang chờ duyệt" |
| 2 | Manager duyệt/từ chối/khóa: `/admin/customer-accounts` (`sp_ApproveCustomerAccount`, `sp_SetCustomerAccountStatus`) |
| 3 | Portal `/portal`: Tổng quan (chăm sóc của tôi, phản hồi của tôi), Gửi phản hồi, Hồ sơ + đổi mật khẩu |
| 4 | Chatbot: khung chat, gợi ý câu hỏi, gọi `sp_AskChatbot`; thẻ nhân viên phụ trách khi không khớp; nút "Gặp nhân viên" mở hội thoại thật (`sp_SendCustomerMessage`) |
| 5 | Quản trị FAQ: `/admin/faqs` CRUD + danh sách `FAQ_UNANSWERED`, thêm FAQ từ câu hỏi chưa trả lời |
| 6 | Chat portal: gửi/nhận, trạng thái chờ, thông báo có tin mới |

**Nghiệm thu:** đăng ký mới → chưa đăng nhập được → Manager duyệt → đăng nhập được; gửi phản hồi
hiện bên nhân viên; chatbot trả lời 3 câu FAQ đúng, câu lạ hiện nhân viên và ghi
`FAQ_UNANSWERED`; thêm FAQ từ câu hỏi đó thì lần sau bot trả lời đúng.

---

## M07 - Admin, thiết lập, kiểm thử, đóng gói

| # | Việc |
|---|---|
| 1 | `/admin`: nhân viên + phòng ban, tài khoản nhân viên (tạo/khóa/đặt lại mật khẩu), nhật ký `AUDIT_LOG` (lọc, phân trang), SLA & giờ làm việc (`WORKING_HOUR`, `HOLIDAY`, `SLA_POLICY`), `/settings` |
| 2 | Hoàn thiện VI/EN: script đối chiếu key `.cshtml` ↔ `.resx`, bỏ key chết, dịch đủ |
| 3 | Responsive điện thoại + rà chuỗi "hợp đồng/hóa đơn/sản phẩm" = 0 |
| 4 | `tests/CcmFnb.Tests`: test nghiệp vụ (Helper/Rules) + test tích hợp trên DB kiểm thử `CcmFnbDB_Test` |
| 5 | `test-results.md`: từng ca PASS/FAIL/BLOCKED đúng thực tế; `bug-report.md` nếu có lỗi |
| 6 | `docker-compose.yml`, `Dockerfile`, `.env.example`, `init.sh` cho `CcmFnbDB`; chạy thử |
| 7 | `README.md`: cách chạy local + Docker + tài khoản demo |
| 8 | Đối chiếu `requirements.md` mục 9 (tiêu chí nghiệm thu), ghi `report.md` bàn giao |

**Nghiệm thu:** build + test sạch; checklist mục 9 của `requirements.md` tick được hết (mục nào
không đạt ghi rõ lý do); app chạy được cả `dotnet run` và Docker.

---

## Ước lượng

| Module | Thời gian |
|---|---|
| M01 Nền móng | 3 - 4 giờ |
| M02 Khách hàng, liên hệ, tìm kiếm | 4 - 5 giờ |
| M03 Chăm sóc, khảo sát | 3 - 4 giờ |
| M04 Phản hồi, khiếu nại | 3 - 4 giờ |
| M05 Dashboard, báo cáo, chat | 3 - 4 giờ |
| M06 Portal, chatbot | 3 - 4 giờ |
| M07 Admin, test, Docker | 3 - 4 giờ |

## Rủi ro và cách xử lý

| Rủi ro | Xử lý |
|---|---|
| Đổi tên DB còn sót | Grep `CustomerCareDB` trong `database/` phải ra 0 kết quả |
| Chép UI cũ kéo theo khái niệm đã bỏ | Grep `contract|invoice|product|service request` trước khi đóng module |
| Scaffold làm mất tùy biến | Tùy biến chỉ nằm trong `ApplicationDbContext.Custom.cs` và partial |
| Dữ liệu mẫu không khớp màn hình mới | Mỗi module rà lại số liệu trên màn hình với truy vấn CSDL |
| Vượt phạm vi (thêm tính năng ngoài `requirements.md`) | Dừng, xin duyệt |

## Việc cần duyệt

Bạn duyệt `requirements.md` + `plan.md` này thì mình bắt đầu **M01** (chưa đụng repo cũ).
