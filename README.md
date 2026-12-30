# GeniusBook

App đọc EPUB cá nhân cho iPhone. Offline, không tài khoản, không quảng cáo, không server.
Yêu cầu bắt buộc: **Volume Down = trang tiếp, Volume Up = trang trước.**

Phát triển từ **Windows, không có máy Mac**. Build trên GitHub Actions (macOS runner), ký và cài trên iPhone bằng công cụ sideload.

> **Trạng thái: Phase 1 — Proof of Concept nút âm lượng. Chưa phải app đọc EPUB.**
> Bản này chỉ có 3 trang văn bản và một nhật ký sự kiện, để trả lời câu hỏi sống-còn:
> nút âm lượng có chuyển trang được trên máy bạn không. Chưa có dòng code EPUB nào,
> và **chưa được test trên iPhone thật lần nào**.

---

## Cấu trúc dự án

```
GeniusBook/
├─ project.yml                      # Cấu hình XcodeGen → sinh ra .xcodeproj trên CI
├─ Support/Info.plist
├─ Sources/
│  ├─ GeniusBookApp.swift           # Entry point
│  ├─ POCReaderView.swift           # Giao diện POC: 3 trang + nút chạm + log
│  ├─ POCReaderModel.swift          # Trạng thái trang và nhật ký
│  ├─ VolumeButtonHandler.swift     # ★ Trái tim của POC: bắt nút âm lượng
│  └─ VolumeViewBridge.swift        # MPVolumeView ẩn (ẩn HUD + ghi lại âm lượng)
├─ .github/workflows/build-ios.yml  # Build IPA không ký
└─ docs/
   ├─ DECISIONS.md                  # Kiến trúc, đánh đổi, giả định — ĐỌC CÁI NÀY TRƯỚC
   └─ IOS_TEST_PLAN.md              # Checklist test trên iPhone thật
```

**Không commit `.xcodeproj`** — nó được sinh lại từ `project.yml` mỗi lần build.

---

## Nút âm lượng hoạt động thế nào (tóm tắt)

iOS **không cho** bắt sự kiện nút âm lượng. App làm gián tiếp:

1. Mở một `AVAudioSession` và theo dõi `outputVolume` bằng KVO.
2. Âm lượng tăng → suy ra Volume Up. Giảm → Volume Down.
3. Sau mỗi lần nhận, **kéo âm lượng về mức nền 0.5**. Nếu không làm vậy, khi âm lượng đã ở 0% hoặc 100% thì nhấn thêm không sinh thay đổi nào và app sẽ không biết gì.
4. Một `MPVolumeView` 1×1 pixel nằm trong cây view để ẩn HUD âm lượng và để ghi lại giá trị âm lượng.

Hệ quả bạn cần chấp nhận: **app giữ âm lượng media ở 50% trong lúc đọc** và trả lại mức cũ khi thoát. Chi tiết và các đánh đổi khác: [docs/DECISIONS.md](docs/DECISIONS.md).

---

## Cách build và cài lên iPhone (từ Windows)

### Bước 0 — Cài công cụ trên PC (chỉ làm 1 lần)

Git chưa có trên máy bạn. Cài bằng winget:

```powershell
winget install --id Git.Git -e
```

```powershell
winget install --id GitHub.cli -e
```

Mở **cửa sổ PowerShell mới** sau khi cài để `git` được nhận.

### Bước 1 — Đưa code lên GitHub

```powershell
cd C:\Users\Admin\Projects\GeniusBook; git init; git add -A; git commit -m "Phase 1: POC nut am luong"
```

```powershell
gh auth login
```

Tạo repo **public** (public để dùng macOS runner miễn phí; private sẽ tính 10× số phút):

```powershell
gh repo create GeniusBook --public --source=. --push
```

### Bước 2 — Lấy file IPA

Workflow tự chạy sau khi push. Xem tiến trình:

```powershell
gh run watch
```

Build xong (~5–10 phút), tải IPA về:

```powershell
gh run download --name GeniusBook-unsigned-ipa --dir .
```

File `GeniusBook.ipa` là bản **chưa ký** — chưa cài được trực tiếp.

### Bước 3 — Ký và cài lên iPhone

Dùng **Sideloadly** (https://sideloadly.io) — đơn giản nhất trên Windows:

1. Cài Sideloadly và **iTunes bản từ apple.com** (không phải bản Microsoft Store).
2. Nối iPhone với PC bằng cáp, bấm *Trust* trên iPhone.
3. Mở Sideloadly, kéo `GeniusBook.ipa` vào, điền Apple ID của bạn, bấm **Start**.
4. Trên iPhone: **Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị** → tin cậy chứng chỉ của bạn.
5. Nếu iOS yêu cầu: **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển** → bật, khởi động lại máy.

**Apple ID và mật khẩu chỉ nhập trực tiếp vào Sideloadly trên máy bạn. Đừng gửi cho tôi, đừng để vào file nào trong repo.** Nếu Apple ID có xác thực 2 lớp, tạo *app-specific password* tại appleid.apple.com.

> **App ký bằng Apple ID miễn phí hết hạn sau ~7 ngày.** Hết hạn thì cài lại y hệt bước 3 (không mất dữ liệu nếu cài đè). Muốn khỏi ký lại: AltStore/SideStore tự gia hạn qua Wi-Fi, hoặc tài khoản Apple Developer 99 USD/năm.

### Bước 4 — Test

Mở [docs/IOS_TEST_PLAN.md](docs/IOS_TEST_PLAN.md), làm theo checklist, ghi kết quả.

---

## Lộ trình

- [x] **Phase 0** — Khảo sát, chốt kiến trúc → `docs/DECISIONS.md`
- [x] **Phase 1** — POC nút âm lượng (code xong, **chưa test máy thật**)
- [ ] **Phase 2** — Build/cài 0 đồng *(workflow đã viết, chưa chạy lần nào)*
- [ ] **Phase 3** — EPUB MVP: import từ Files, parse, mục lục, lưu vị trí đọc
- [ ] **Phase 4** — Thư viện sách, bìa, font/size/theme, hoàn thiện

Phase 3 chỉ bắt đầu **sau khi** phần A của test plan PASS trên iPhone thật.
