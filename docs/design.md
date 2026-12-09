# UI design: Quán ăn Phố Xanh - Customer Care

Tài liệu mô tả khung giao diện dùng chung, bảng màu, danh sách trang và nội dung từng trang của
ứng dụng `CcmFnb`. Mỗi trang ghi rõ khung nhìn / thủ tục nguồn trong `CcmFnbDB` để ứng dụng không
phải đoán. Phạm vi nghiệp vụ: xem `docs/requirements.md`.

---

## 1. Người dùng và vai trò

| Vai trò (`ACCOUNT.Role`) | Làm gì trên web | Trang sau khi đăng nhập |
|---|---|---|
| **Manager** | Xem và sửa mọi thứ; quản trị nhân viên, tài khoản, tài khoản cổng, loại/quy tắc chăm sóc, SLA và giờ làm việc, FAQ, nhật ký, thiết lập | Dashboard |
| **Sales** | Quản lý khách hàng, nhập CSV, ghi liên hệ; xem chăm sóc; xem báo cáo khách hàng | Dashboard |
| **Support** | Ghi liên hệ, làm công việc chăm sóc, xử lý phản hồi, trả lời chat; chỉ xem khách hàng | Dashboard |
| **Khách hàng** (`CUSTOMER_ACCOUNT`, phải được duyệt) | Xem chăm sóc và phản hồi của mình, gửi phản hồi, khảo sát, chat/chatbot, sửa hồ sơ | Cổng khách hàng `/portal` |

Nguyên tắc: mỗi người chỉ thấy menu và nút vai trò mình được dùng, **và** máy chủ vẫn kiểm tra
quyền. `employeeID` và vai trò luôn lấy từ claim, không từ form.

---

## 2. Phong cách và bảng màu

Phong cách: sáng, gọn, nhiều khoảng trắng, ưu tiên bảng và con số dễ đọc. Màu mạnh chỉ dùng cho nút
chính và trạng thái.

### 2.1. Biến màu (CSS variables)

```css
:root {
  /* Brand */
  --primary:        #2563EB;
  --primary-hover:  #1D4ED8;
  --primary-soft:   #EFF6FF;
  --accent:         #0D9488;

  /* Background and text */
  --bg-page:        #F8FAFC;
  --bg-card:        #FFFFFF;
  --bg-sidebar:     #334155;
  --sidebar-fg:     #E2E8F0;
  --sidebar-fg-strong: #FFFFFF;
  --sidebar-hover:  rgba(255, 255, 255, .12);
  --sidebar-line:   rgba(255, 255, 255, .16);
  --bg-topbar:      #E2E8F0;
  --topbar-fg:      #0F172A;
  --topbar-line:    #CBD5E1;
  --bg-brand:       #334155;
  --border:         #E2E8F0;
  --text:           #0F172A;
  --text-muted:     #475569;
  --text-on-dark:   #E2E8F0;

  /* Status */
  --success:        #16A34A;  --success-soft: #DCFCE7;
  --info:           #0284C7;  --info-soft:    #E0F2FE;
  --warning:        #D97706;  --warning-soft: #FEF3C7;
  --danger:         #DC2626;  --danger-soft:  #FEE2E2;
  --neutral:        #64748B;  --neutral-soft: #F1F5F9;
}
```

### 2.2. Badge theo dữ liệu (nền nhạt, chữ đậm)

| Nhóm | Giá trị | Màu |
|---|---|---|
| Phản hồi, ưu tiên | 1 Cao / 2 Trung bình / 3 Thấp | danger / warning / neutral |
| Phản hồi, trạng thái | New (mới) | info |
| | InProgress (đang xử lý) | warning |
| | Resolved (đã giải quyết) | success |
| | Closed (đã đóng) | neutral |
| Phản hồi, bước xử lý (`FEEDBACK_HISTORY.Step`) | Assign, Investigate, Respond, Resolve, Close, Escalate, Note | neutral, info, info, success, neutral, danger, neutral |
| Công việc chăm sóc | Quá hạn / Hôm nay / Sắp tới / Sau này | danger / warning / info / neutral |
| Công việc chăm sóc, trạng thái | Planned / Done / Cancelled | info / success / neutral |
| Sức khỏe khách | Good / Watch / AtRisk | success / warning / danger |
| Tài khoản cổng | Pending / Approved / Rejected / Locked | warning / success / danger / neutral |
| Leo thang khiếu nại | 0 / 1 / 2 | neutral / warning / danger |

Quy tắc: đỏ chỉ dùng cho lỗi, hủy và quá hạn. Màu không bao giờ là tín hiệu duy nhất; badge luôn có chữ.

### 2.3. Chữ và khoảng cách

- Font: **Be Vietnam Pro**, fallback `Inter, system-ui, sans-serif`.
- Cỡ chữ: tiêu đề trang 24px đậm; tiêu đề thẻ 16px đậm; thân 14px; chú thích 12px.
- Khoảng cách bội số 4px (8, 12, 16, 24, 32). Bo góc thẻ 12px, nút và ô nhập 8px. Đổ bóng rất nhẹ,
  ưu tiên đường viền 1px `--border`.
- Ngày hiển thị `dd/MM/yyyy`, giờ `HH:mm` ở cả hai ngôn ngữ. Điểm hài lòng một chữ số thập phân
  (`4,5` tiếng Việt / `4.5` tiếng Anh).

### 2.4. Giao diện tối

Một bảng màu duy nhất: cùng tên biến được khai báo lại dưới `[data-theme="dark"]`, nên trang nào chỉ
dùng biến và class dùng chung là chạy được ở cả hai giao diện. Việc chọn giao diện là một thuộc tính
trên `<html>`, quyết định ở máy chủ nên không bị nháy trước khi CSS áp dụng.

```css
[data-theme="dark"] {
  --primary: #60A5FA;  --primary-hover: #93C5FD;  --primary-soft: #1E3A5F;  --accent: #2DD4BF;
  --bg-page: #0B1220;  --bg-card: #151E31;  --bg-soft: #1C2740;
  --bg-sidebar: #1E293B;  --sidebar-fg: #E2E8F0;  --sidebar-fg-strong: #FFFFFF;
  --sidebar-hover: rgba(255, 255, 255, .08);  --sidebar-line: rgba(255, 255, 255, .10);
  --bg-topbar: #151E31;  --topbar-fg: #E8EEF8;  --topbar-line: #27334D;
  --bg-brand: #1E293B;
  --border: #27334D;
  --text: #E8EEF8;  --text-muted: #9FB0CC;  --text-on-dark: #E2E8F0;  --text-on-primary: #0B1220;

  --success: #4ADE80;  --success-soft: #14351F;  --success-ink: #BBF7D0;
  --info:    #38BDF8;  --info-soft:    #0C2C43;  --info-ink:    #BAE6FD;
  --warning: #FBBF24;  --warning-soft: #3A2A08;  --warning-ink: #FDE68A;
  --danger:  #F87171;  --danger-soft:  #3D1417;  --danger-ink:  #FECACA;
  --neutral: #94A3B8;  --neutral-soft: #1C2740;  --neutral-ink: #CBD5E1;
}
```

- Nền badge "soft" thành sắc đậm cùng tông, chữ là sắc nhạt cùng tông (`--*-ink`); bảng màu của mục
  2.2 không đổi.
- Trạng thái vẫn hiện kèm chữ hoặc icon, không chỉ màu.
- Khung chỉ có ba bề mặt có tên: sidebar (`--bg-sidebar`), topbar (`--bg-topbar`), panel đăng nhập
  (`--bg-brand`). Trang không tự đặt màu.

---

## 3. Khung dùng chung

### 3.1. Khung trang (sau khi đăng nhập)

```
┌──────────────┬──────────────────────────────────────────────────┐
│              │  TOPBAR:  [☰] [🔍 Tìm khách...] 🔔3  VI  🌙  👤  │
│   SIDEBAR    ├──────────────────────────────────────────────────┤
│   (menu)     │  PAGE TITLE                     [Nút hành động]  │
│              │ ┌──────────────────────────────────────────────┐ │
│  Logo        │ │             NỘI DUNG TRANG                   │ │
│  ─────────   │ │   (thẻ, bộ lọc, bảng, form...)               │ │
│  Dashboard   │ │                                              │ │
│  Khách hàng  │ └──────────────────────────────────────────────┘ │
│  Liên hệ     │                                                  │
│  Chăm sóc    │                                                  │
│  Phản hồi    │                                                  │
│  Hộp thư     │                                                  │
│  Báo cáo     │                                                  │
│  ─────────   │                                                  │
│  Quản trị    │                                                  │
└──────────────┴──────────────────────────────────────────────────┘
```

### 3.2. Thành phần khung

**Sidebar** (nền `--bg-sidebar`, chữ `--sidebar-fg`)
- Rộng 256px; màn hình nhỏ thành drawer mở bằng nút ☰.
- Mục đang mở: nền `--primary`, chữ trắng.
- Menu theo vai trò (mục 5.2). Mục "Quản trị" chỉ Manager, ngăn bằng đường kẻ.
- Cuối sidebar: tên và vai trò người dùng (bấm vào mở `/profile`) và nút đăng xuất (POST).

**Topbar** (cao 64px, nền `--bg-topbar`, viền dưới `--topbar-line`)
- Nút thu gọn/mở sidebar.
- **Ô tìm nhanh**: gõ tên khách để gợi ý (tối đa 8), Enter hoặc "xem tất cả" mở `/search?q=`
  (`sp_GlobalSearch` gồm Khách hàng, Chăm sóc, Phản hồi).
- **Chuông thông báo** (M05) hiện tổng số, mở ra danh sách nhóm:
  - Công việc chăm sóc quá hạn và đến hạn hôm nay (`vw_CareAlerts`, `vw_CareSchedule`)
  - Phản hồi quá hạn xử lý (`vw_FeedbackSla`, `vw_OpenFeedback`)
  - Hội thoại chat đang chờ nhân viên (`vw_ConversationInbox`)
- Công tắc ngôn ngữ VI/EN và sáng/tối.
- Tên người dùng (viết tắt) và nút "Đăng xuất".

**Vùng nội dung**
- Nền `--bg-page`, đệm 24px, rộng tối đa 1440px.
- Dòng đầu: tiêu đề trang và nút hành động chính; nút phụ viền xám.
- Nội dung nằm trong thẻ trắng bo góc.

**Thông báo hành động**: toast góc trên phải (xanh thành công, đỏ lỗi), tự tắt sau vài giây
(`window.ccmToast`). Lỗi nghiệp vụ từ CSDL không bao giờ hiện SQL: mã lỗi (`THROW 500xx`, vi phạm
CHECK, unique index) được dịch thành khóa resource và câu người dùng đọc nằm trong ngôn ngữ họ chọn.

### 3.3. Responsive

| Màn hình | Hành vi |
|---|---|
| ≥ 1280px | Sidebar mở, bảng hiện đủ cột |
| 768 – 1279px | Sidebar thu gọn, ẩn cột phụ |
| < 768px | Sidebar thành drawer (☰), bảng thành danh sách thẻ, form một cột |

### 3.4. Thành phần dùng chung

| Thành phần | Mô tả |
|---|---|
| Thẻ KPI | Số lớn, nhãn, icon, bấm mở trang liên quan |
| Bảng dữ liệu | Sắp xếp theo cột, phân trang 10/20/50, hover dòng, cột hành động cuối |
| Thanh lọc | Ô tìm + vài ô chọn + nút xóa lọc; trạng thái lọc nằm trong URL |
| Badge | Theo bảng mục 2.2 |
| Hộp thoại xác nhận | Dùng cho hành động nguy hiểm (ngừng chăm sóc khách, hủy công việc) |
| Form | Nhãn trên ô nhập, `*` cho bắt buộc, lỗi ngay dưới ô |
| Trạng thái rỗng | Icon + mô tả + nút hành động |
| Trạng thái tải | Skeleton, không dùng spinner toàn trang |
| Dòng thời gian | Lịch sử liên hệ / xử lý phản hồi |

---

## 4. Bản đồ trang

```
/login
/register                                 Khách tự đăng ký tài khoản cổng (chờ Manager duyệt)
/                                         Dashboard
├── /customers                            Danh sách (lọc, phân trang, thao tác hàng loạt)
│   ├── /customers/create                   Thêm khách
│   ├── /customers/import                   Nhập CSV (Manager/Sales)
│   ├── /customers/{id}                     Chi tiết (tab Tổng quan, Liên hệ, Chăm sóc, Phản hồi)
│   └── /customers/{id}/edit                Sửa
├── /contacts                             Lịch sử liên hệ
├── /care                                 Công việc chăm sóc (Hôm nay | Sắp tới | Của tôi | Tất cả)
├── /feedbacks                            Danh sách phản hồi
│   └── /feedbacks/{id}                     Xử lý theo bước
├── /inbox                                Hộp thư chat dùng chung
│   └── /inbox/{id}                         Một hội thoại
├── /reports                              Báo cáo (tab Khách hàng | Chăm sóc | Phản hồi - KPI)
├── /search                               Tìm kiếm toàn cục
├── /admin
│   ├── /admin/employees                  Nhân viên và phòng ban
│   ├── /admin/accounts                   Tài khoản nhân viên
│   ├── /admin/customer-accounts          Tài khoản cổng khách tự đăng ký (duyệt/từ chối/khóa)
│   ├── /admin/care-types                 Loại chăm sóc
│   ├── /admin/care-rules                 Quy tắc chăm sóc và SLA
│   ├── /admin/working-hours              Giờ làm việc và ngày lễ
│   ├── /admin/faqs                       Danh mục FAQ và câu hỏi chatbot chưa trả lời
│   └── /admin/audit-logs                 Nhật ký hệ thống
├── /settings                              Thiết lập hệ thống (Manager)
├── /profile                               Hồ sơ, đổi mật khẩu
├── /access-denied                         Không có quyền (403)
├── /portal                                Cổng khách hàng
│   ├── /portal/feedback                     Gửi phản hồi
│   ├── /portal/chat                         Chatbot + chat với nhân viên
│   └── /portal/profile                      Hồ sơ khách
└── 404 · 500
```

---

## 5. Quyền theo trang

### 5.1. Ma trận

Ký hiệu: **X** xem, **S** thêm/sửa, **–** không có quyền.

| Trang | Manager | Sales | Support |
|---|---|---|---|
| Dashboard | X | X | X |
| Khách hàng | X, S | X, S | X |
| Nhập CSV khách hàng | X, S | X, S | – |
| Liên hệ | X, S | X, S | X, S |
| Chăm sóc | X, S | X | X, S |
| Phản hồi | X, S | – | X, S |
| Hộp thư chat | X, S | X, S | X, S |
| Báo cáo Khách hàng | X | X | – |
| Báo cáo Chăm sóc, KPI phản hồi | X | – | X |
| Tìm kiếm toàn cục | X | X | X |
| Nhân viên, tài khoản, tài khoản cổng, nhật ký, FAQ, cấu hình | X, S | – | – |
| Thiết lập hệ thống `/settings` | X, S | – | – |
| Công tắc ngôn ngữ và giao diện | X | X | X |
| Cổng khách hàng | – | – | – (chỉ vai trò Customer) |

Truy cập trang không có quyền chuyển tới 403.

### 5.2. Menu theo vai trò

- **Manager**: Dashboard, Khách hàng, Liên hệ, Chăm sóc, Phản hồi, Hộp thư, Báo cáo, Quản trị, Thiết lập.
- **Sales**: Dashboard, Khách hàng, Liên hệ, Chăm sóc (chỉ xem), Hộp thư, Báo cáo (khách hàng).
- **Support**: Dashboard, Khách hàng (chỉ xem), Liên hệ, Chăm sóc, Phản hồi, Hộp thư, Báo cáo (chăm sóc).

---

## 6. Chi tiết trang

### 6.1. Đăng nhập `/login`, đăng ký `/register`
- Hai cột: bên trái khối màu `--primary` / `--bg-brand` với tên hệ thống; bên phải form.
- Trường: Tên đăng nhập, Mật khẩu (có nút hiện/ẩn). Nút đăng nhập chiếm hết chiều rộng cột.
- Dữ liệu: `ACCOUNT` (xác thực hash, `IsActive = 1`). Đăng nhập xong lưu `EmployeeID`; mỗi kết nối
  CSDL chạy `sp_set_session_context N'EmployeeID', <EmployeeID>` để nhật ký ghi đúng người.
- Lỗi: "Sai tên đăng nhập hoặc mật khẩu" (không nói sai cái nào). Tài khoản bị khóa báo riêng, chỉ
  sau khi mật khẩu đúng.
- `/register`: khách nhập họ tên, giới tính, ngày sinh, SĐT, email, tên đăng nhập, mật khẩu; ghi qua
  `sp_RegisterCustomerAccount`, hiện khối "đang chờ duyệt", không tự đăng nhập.

### 6.2. Dashboard `/`
- Thẻ KPI (bấm được): tổng khách hàng, khách mới trong tháng, việc chăm sóc hôm nay, việc quá hạn,
  phản hồi đang mở, phản hồi quá hạn, điểm hài lòng trung bình, chat đang chờ.
- Dữ liệu: `sp_DashboardSummary`.
- Hai cột: "Việc chăm sóc hôm nay / quá hạn" (`vw_CareSchedule`) và "Phản hồi cần xử lý"
  (`vw_OpenFeedback`, sắp theo ưu tiên rồi hạn).
- Manager thấy thêm thẻ "Khách hàng cần chú ý" (`vw_NeglectedCustomers`, `vw_CustomerHealth`).

### 6.3. Danh sách khách hàng `/customers`
- **Lọc**: từ khóa (tên, SĐT, email), nguồn khách, trạng thái chăm sóc, giới tính, nhân viên phụ trách,
  "khách của tôi".
- **Bảng**: Họ tên, Giới tính, Ngày sinh (kèm tuổi), SĐT, Email, Nguồn, Nhân viên phụ trách, Trạng
  thái, Thao tác. Phân trang 10/20/50.
- **Thao tác hàng loạt** (Manager/Sales): giao nhân viên phụ trách, ngừng/kích hoạt chăm sóc; tối đa
  100 khách một lần.
- Nút "+ Thêm khách" và "Nhập CSV".
- Dữ liệu: `sp_SearchCustomer`, `vw_CustomerOverview`.

### 6.4. Thêm / sửa khách hàng
- Trường: Họ tên*, Giới tính*, Ngày sinh*, SĐT, Email, Tỉnh/Thành*, Phường/Xã*, Địa chỉ chi tiết,
  Nguồn khách, Nhân viên phụ trách, Ghi chú.
- Bắt buộc **ít nhất một** trong SĐT hoặc Email (`CHK_Customer_Contact`); SĐT 9–15 số
  (`CHK_Customer_Phone`); ngày sinh không ở tương lai (`CHK_Customer_DateOfBirth`).
- Email trùng báo lỗi ngay dưới ô (`UX_Customer_Email`). Tỉnh chọn trước, phường lọc theo tỉnh
  (`PROVINCE`, `WARD`).
- Không có trường hạng khách: hạng do hệ thống tính và đã bỏ khỏi phạm vi.

### 6.5. Chi tiết khách hàng `/customers/{id}`
- Đầu trang: tên, tuổi, SĐT/email, badge trạng thái và sức khỏe (`vw_CustomerHealth`), nút Sửa,
  nút Ngừng/Kích hoạt chăm sóc (có hộp thoại xác nhận, gọi `sp_SetCustomerStatus`).
- Bốn tab: **Tổng quan** (thông tin, địa chỉ, điểm sức khỏe và xu hướng `vw_CustomerHealthTrend`,
  lần chăm sóc gần nhất), **Liên hệ** (`vw_InteractionHistory`), **Chăm sóc** (`CARE`), **Phản hồi**.
- Tab nào không có dữ liệu hiện trạng thái rỗng riêng, không hiện số 0 giả.

### 6.6. Liên hệ `/contacts`
- **Lọc**: khách, nhân viên, kênh, khoảng thời gian.
- **Bảng**: Thời điểm, Khách, Nhân viên, Kênh (điện thoại, email, Zalo, tại chỗ), Nội dung, Kết quả.
- Nút "+ Ghi nhận liên hệ": Khách*, Kênh*, Nội dung, Kết quả. Nhân viên và thời điểm lấy tự động.
- Dữ liệu: `CONTACT`.

### 6.7. Chăm sóc `/care`
Bốn tab: **Hôm nay**, **Sắp tới**, **Của tôi**, **Tất cả**.
- Dòng công việc: khách, SĐT (bấm gọi được trên điện thoại), loại, nội dung, ngày hẹn, badge trạng
  thái / mức đến hạn, nút hành động.
- **Thẻ nhắc sinh nhật**: khách đang hoạt động có sinh nhật trong tháng (ngày, tuổi, còn mấy ngày,
  SĐT, lối tắt ghi nhận chăm sóc). Ẩn khi không có ai.
- **Thêm việc**: Khách*, Loại* (Sinh nhật, Sau buổi phục vụ, Khảo sát, Cảm ơn, Khác), Nội dung, Ngày
  hẹn. Trường **điểm hài lòng (1–5 sao) chỉ hiện khi Loại = Survey** (`CHK_Care_SatisfactionScore`).
  Ngày hẹn không được trước ngày chăm sóc.
- **Hoàn thành** (`sp_CompleteCare`): ghi kết quả, điểm hài lòng, ngày hẹn lần sau. **Đổi lịch**
  (`sp_RescheduleCare`) và **Hủy** (`sp_CancelCare`, có xác nhận).
- Việc sinh tự động theo quy tắc (`sp_GenerateCareTasks`, `sp_RunCareJobs`): sinh nhật, sau buổi phục
  vụ, khảo sát, nhắc liên hệ lại khách lâu không chăm sóc.
- Dữ liệu: `vw_CareSchedule`, `vw_MyCareTasks`, `vw_CareAlerts`.

### 6.8. Phản hồi / khiếu nại `/feedbacks`
- **Thẻ đếm đầu trang**: Mới, Đang xử lý, Quá hạn (bấm để lọc nhanh).
- **Bảng**: Ưu tiên, Khách, Loại, Nội dung rút gọn, Trạng thái, Người xử lý (hoặc "Chưa giao" kèm nút
  Giao), Hạn xử lý (đỏ khi quá hạn). Mặc định hiện phản hồi chưa đóng.
- **Chi tiết `/feedbacks/{id}`**: nội dung đầy đủ, thông tin khách, người xử lý, hạn xử lý và **thời
  gian còn lại**, cảnh báo quá hạn + mức leo thang, nguyên nhân (`CauseCategory`), hướng giải quyết
  (`Resolution`), đã phản hồi khách chưa.
- **Luồng bước** (mỗi bước ghi `FEEDBACK_HISTORY` với `Step`, người làm, thời điểm, ghi chú):
  1. **Tiếp nhận** — phản hồi mới (`New`), chưa giao.
  2. **Phân công** — chọn nhân viên (`sp_AssignFeedback`, tự chuyển `InProgress`).
  3. **Xác định nguyên nhân, hướng giải quyết** — chọn nhóm nguyên nhân (Món ăn, Phục vụ, Không gian,
     Giá, Khác), nhập hướng giải quyết (`sp_ResolveFeedback` / `sp_AddFeedbackStep`, `Step = Investigate`).
  4. **Phản hồi khách** — đánh dấu đã phản hồi (`RespondedToCustomer`, `Step = Respond`).
  5. **Đóng** — `sp_UpdateFeedbackStatus` sang `Resolved`/`Closed`, hệ thống tự điền `ResolvedDate`.
- Quy tắc báo cho người dùng: chưa giao nhân viên thì không chuyển được sang Đang xử lý/Đã giải
  quyết/Đã đóng (lỗi 50004).
- **Hạn xử lý tính theo giờ làm việc** (M18): bảng `WORKING_HOUR` (mặc định Thứ 2–Thứ 6,
  08:00–17:00) và các ngày trong `HOLIDAY` được bỏ qua; hạn trống được `fn_AddWorkingHours` điền từ
  `SLA_POLICY`. Phản hồi quá hạn được `sp_EscalateOverdueFeedback` nâng ưu tiên và leo thang.
- **Form phản hồi mới** (nhân viên nhận qua điện thoại/tại chỗ): Khách*, Loại* (Khiếu nại, Góp ý,
  Phản hồi chung, Khen ngợi), Kênh*, Nội dung*, Ưu tiên, Hạn xử lý (để trống thì hệ thống tính).
- Dữ liệu: `vw_OpenFeedback`, `vw_FeedbackSla`, `FEEDBACK_HISTORY`.

### 6.9. Hộp thư chat `/inbox`
- Tab **Đang chờ** (chưa ai nhận) và **Của tôi**; mỗi dòng: khách, tin cuối, thời điểm, cờ vi phạm hạn
  phản hồi.
- Mở một hội thoại: lịch sử tin, ô trả lời, nút nhận hội thoại (`sp_AssignConversation`), trả lời
  (`sp_SendStaffMessage`), đóng (`sp_CloseConversation`).
- `sp_RunChatJobs` tính cờ vi phạm; `vw_ConversationInbox` là nguồn danh sách.
- Tin nhắn tự cập nhật bằng polling nhẹ, không tải lại cả trang.

### 6.10. Báo cáo `/reports`
Chia tab theo quyền:

| Tab | Nội dung | Nguồn |
|---|---|---|
| Khách hàng | Khách theo nguồn, giới tính, mức hoạt động; bảng khách mới theo tháng | `vw_CustomerOverview`, `sp_MonthlyCareStats` |
| Chăm sóc | Số việc chăm sóc theo tháng và loại, điểm hài lòng trung bình | `sp_MonthlyCareStats`, `vw_SatisfactionScores` |
| Phản hồi - KPI | Phản hồi theo trạng thái/loại/nguyên nhân, tỷ lệ đúng hạn, thời gian xử lý trung bình | `vw_FeedbackSla`, `sp_CareKpiReport` |

Mỗi tab có nút "Xuất CSV" (ghi bằng `Helpers/CsvWriter.cs`). Mỗi tab có trạng thái rỗng riêng.

### 6.11. Quản trị `/admin` (Manager)

| Trang | Nội dung |
|---|---|
| Nhân viên và phòng ban | `EMPLOYEE` kèm phòng ban, chức vụ; mỗi phòng ban chỉ một trưởng phòng (báo lỗi thân thiện khi vi phạm) |
| Tài khoản | Tạo tài khoản cho nhân viên (mỗi người một tài khoản), gán vai trò, khóa/mở (`IsActive`), đặt lại mật khẩu (hiện mật khẩu tạm một lần, không ghi log) |
| Tài khoản cổng | Khách tự đăng ký từ `/register`: khách, tên đăng nhập, liên hệ, ngày đăng ký, trạng thái, người quyết định. Duyệt / từ chối kèm lý do / khóa (`vw_CustomerAccountList`, `sp_ApproveCustomerAccount`, `sp_SetCustomerAccountStatus`) |
| Loại chăm sóc | `CARE_TYPE` CRUD: mã, tên, mô tả, đang dùng hay không |
| Quy tắc chăm sóc & SLA | `CARE_RULE` (sự kiện: Sinh nhật, Phản hồi đã giải quyết, Lâu không chăm sóc; số ngày, loại việc sinh ra) và `SLA_POLICY` (hạn phản hồi theo ưu tiên) |
| Giờ làm việc | `WORKING_HOUR` theo thứ trong tuần và `HOLIDAY` (ngày lễ) — cơ sở tính hạn xử lý |
| FAQ & câu hỏi chưa trả lời | `FAQ` CRUD (câu hỏi, trả lời, từ khóa, chủ đề, thứ tự) và `FAQ_UNANSWERED` (đánh dấu đã xử lý khi đã bổ sung FAQ) |
| Nhật ký | `AUDIT_LOG` lọc theo nhân viên, bảng, hành động, khoảng thời gian |

### 6.12. Thiết lập `/settings`
Mặc định toàn hệ thống trong `SETTINGS` (`Language`, `Theme`, `PageSize`), đọc qua `vw_SystemSettings`,
lưu theo nút của từng dòng. Lựa chọn riêng của mỗi nhân viên không hiện ở đây; `vw_EffectiveSettings`
cho biết người dùng hiện tại thực sự nhận giá trị nào.

### 6.13. Hồ sơ `/profile`
Xem thông tin của mình, đổi mật khẩu (mật khẩu cũ, mật khẩu mới, xác nhận). Mật khẩu mới băm bằng
`PasswordHasher`, không dùng SHA2 như dữ liệu mẫu.

### 6.14. Tìm kiếm `/search`
Kết quả nhóm theo Khách hàng / Công việc chăm sóc / Phản hồi (`sp_GlobalSearch`), tối đa 5 dòng mỗi
nhóm, có lối "xem tất cả" mở danh sách đã lọc sẵn. Gõ dưới 2 ký tự thì chưa gọi CSDL.

### 6.15. Cổng khách hàng `/portal`
- **Tổng quan**: việc chăm sóc sắp tới và đã làm của tôi, phản hồi của tôi và trạng thái xử lý, điểm
  hài lòng lần gần nhất.
- **Gửi phản hồi** (`/portal/feedback`): loại, nội dung; kênh tự ghi `Portal`.
- **Chat** (`/portal/chat`): khung chatbot gợi ý câu hỏi thường gặp (`sp_AskChatbot`); câu có trong
  FAQ trả lời ngay; câu không khớp hiện thẻ **nhân viên phụ trách** (tên, SĐT, email, phòng ban) và
  nút "Gặp nhân viên" mở chat thật; câu hỏi được ghi vào `FAQ_UNANSWERED`.
- **Hồ sơ** (`/portal/profile`): xem/sửa liên hệ của mình, đổi mật khẩu.
- Khách chưa được duyệt hoặc bị khóa không vào được cổng.

### 6.16. Trang lỗi
- **403** (`/access-denied`): "Bạn không có quyền truy cập trang này" + nút về Dashboard.
- **404**: "Không tìm thấy trang" + nút về Dashboard.
- **500**: thông báo chung, không lộ chi tiết kỹ thuật.

---

## 7. Luồng chính (kiểm tra khi demo)

1. **Khách mới**: Khách hàng → Thêm → ghi liên hệ → giao nhân viên phụ trách.
2. **Chăm sóc định kỳ**: Chăm sóc → việc hôm nay → hoàn thành (ghi điểm hài lòng, hẹn lần sau) →
   điểm sức khỏe và báo cáo cập nhật.
3. **Khiếu nại**: khách gửi từ cổng → Tiếp nhận → Phân công → khai báo nguyên nhân + hướng giải
   quyết → phản hồi khách → Đóng; lịch sử đủ bước, quá hạn thì leo thang.
4. **Chatbot**: khách hỏi câu có trong FAQ → trả lời đúng; câu lạ → hiện nhân viên phụ trách và ghi
   `FAQ_UNANSWERED`; Manager bổ sung FAQ → lần sau trả lời đúng.
5. **Phân quyền**: lần lượt đăng nhập `john` (Manager), `mary` (Sales), `david` (Support) để thấy menu
   và quyền khác nhau.

---

## 8. Thứ tự làm việc

| Giai đoạn | Việc | Ghi chú |
|---|---|---|
| M01 | Khung dự án, CSDL, EF, đăng nhập, phân quyền, layout dùng chung | Làm trước để trang sau dùng lại |
| M02 | Khách hàng, liên hệ, tìm kiếm, thông báo | Trang trung tâm |
| M03 | Chăm sóc, khảo sát, cấu hình chăm sóc | |
| M04 | Phản hồi, quy trình xử lý, leo thang | Nhiều logic nhất |
| M05 | Dashboard, báo cáo, hộp thư chat | Làm khi đã có dữ liệu thật |
| M06 | Cổng khách hàng, chatbot, FAQ | |
| M07 | Quản trị, thiết lập, VI/EN, kiểm thử, Docker | |

---

## 9. Danh sách kiểm tra trước khi nộp

- [ ] Mọi trang kiểm tra quyền ở máy chủ.
- [ ] Mật khẩu băm bằng `PasswordHasher`, không lưu thô, không còn SHA2 không muối.
- [ ] Mọi truy vấn dùng tham số (không nối chuỗi SQL).
- [ ] Mỗi kết nối CSDL đặt `SESSION_CONTEXT('EmployeeID')` để nhật ký ghi đúng người.
- [ ] Xóa khách chỉ dùng "Ngừng chăm sóc" (`sp_SetCustomerStatus`), không xóa cứng.
- [ ] Lỗi SQL được dịch thành câu rõ ràng theo ngôn ngữ người dùng, không hiện SQL hay tên constraint.
- [ ] Giao diện dùng được trên điện thoại, cả VI và EN, cả sáng và tối.
