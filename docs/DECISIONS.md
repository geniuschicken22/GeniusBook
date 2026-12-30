# GeniusBook — Kiến trúc, đánh đổi, giả định

Cập nhật: 2026-12-30 · Giai đoạn: Phase 1 (POC nút âm lượng), **chưa test trên iPhone thật**.

---

## 1. Sự thật kỹ thuật đã kiểm chứng (và mức độ chắc chắn)

| # | Khẳng định | Mức độ | Nguồn |
|---|---|---|---|
| 1 | iOS **không có API công khai** để bắt sự kiện nhấn nút âm lượng vật lý | Chắc chắn cao | Apple Developer Forums, nhiều thread; không có API nào trong tài liệu Apple |
| 2 | Cách duy nhất khả dụng: KVO trên `AVAudioSession.outputVolume`, suy ra chiều nhấn từ hướng thay đổi | Chắc chắn cao | JPSVolumeButtonHandler và các thư viện tương tự đều làm vậy |
| 3 | Ở 0% hoặc 100%, nhấn tiếp **không sinh sự kiện** | Chắc chắn cao | Giới hạn bản chất: không có thay đổi giá trị thì không có callback |
| 4 | Khắc phục (3) bằng cách luôn kéo âm lượng về một mức nền (0.5) sau mỗi lần nhấn | Chắc chắn cao về nguyên lý, **chưa đo trên máy thật** | Kỹ thuật chuẩn của JPSVolumeButtonHandler |
| 5 | Ẩn HUD âm lượng: cần một `MPVolumeView` **đang hiển thị** trong cây view | Khá chắc, **chưa kiểm chứng trên iOS hiện hành** | Tài liệu cộng đồng; Apple không cam kết hành vi này |
| 6 | `AVSystemController_SystemVolumeDidChangeNotification` (cách cũ) đã **chết từ iOS 15** | Chắc chắn cao | Báo cáo rộng rãi; ta không dùng |
| 7 | iOS 18 có lỗi: sau khi deactivate rồi activate lại session, `outputVolume` trả giá trị **cũ** | Có báo cáo + kỹ sư Apple DTS xác nhận chưa có workaround | Apple Developer Forums thread về iOS 18 |
| 8 | GitHub Actions cho macOS runner **miễn phí với repo public**; repo private tính 10× phút | Chắc chắn cao | Tài liệu GitHub Actions |
| 9 | App ký bằng Apple ID miễn phí **hết hạn ~7 ngày**, phải ký lại | Chắc chắn cao theo thông lệ, **cần xác nhận lại với tài khoản của bạn** | Thông lệ Apple; chưa đọc văn bản chính thức nào cam kết con số |
| 10 | Readest có tính năng chuyển trang bằng nút cứng | Chỉ thấy ghi chú phát hành trên App Store, **không xem được mã nguồn** | App Store changelog |

**Chưa xác minh được:** mã nguồn iOS thực tế của Readest cho phần nút âm lượng. Không tìm thấy khi tra cứu. Vì vậy **không có dòng code nào trong dự án này sao chép từ Readest** — toàn bộ `VolumeButtonHandler.swift` viết mới, nên không có vướng mắc license.

---

## 2. Bảng so sánh phương án

| Phương án | Khả thi từ Windows | Chi phí | Rủi ro | Đáp ứng nút âm lượng | Bảo trì |
|---|---|---|---|---|---|
| **Swift native thuần + WKWebView cho phần đọc** ← **CHỌN** | Có (build trên macOS runner) | 0đ với repo public | Thấp–TB: không xem trước UI trên Windows cho phần native | **Tốt nhất** — truy cập thẳng AVAudioSession, không qua lớp trung gian | Tốt, ít phụ thuộc |
| Capacitor + plugin Swift tự viết | Có, nhưng cần CocoaPods/Node trong CI | 0đ | TB–Cao: thêm Node, Pods, plugin bridge; nhiều thứ hỏng được | Tốt (plugin vẫn gọi AVAudioSession) | TB — nhiều lớp |
| Tauri v2 iOS + plugin Swift | Có, nhưng phức tạp | 0đ | **Cao** — toolchain Rust + iOS còn mới, khó debug từ xa | Tốt về lý thuyết | Kém với người mới |
| Fork Readest | Có | 0đ | **Cao** — codebase lớn, chưa đọc được phần volume, license chưa kiểm tra | Chưa rõ | Kém — phải hiểu cả dự án người khác |
| Swift native 100% (tự parse + render EPUB bằng Swift) | Có | 0đ | Cao — tự dựng engine dàn trang EPUB là việc rất lớn | Tốt nhất | Kém — khối lượng quá lớn |

### Phương án chính
**Vỏ native Swift mỏng + WKWebView chạy engine đọc EPUB bằng JS (epub.js hoặc foliate-js), nhúng sẵn trong app.**

Lý do:
- Phần rủi ro nhất (nút âm lượng) nằm ở Swift, gọi thẳng API hệ thống, không qua lớp trung gian nào.
- Phần tốn công nhất (dàn trang, font, theme, mục lục, tiếng Việt có dấu) do engine web lo — và **bạn phát triển/thử được ngay trên Chrome ở Windows**, không cần build lên iPhone. Đây là điểm quyết định: mỗi vòng build + sideload mất ~10 phút, không thể dùng nó để chỉnh CSS.
- Không CocoaPods, không Node trong CI, không SPM dependency. Chỉ XcodeGen + xcodebuild.

### Phương án dự phòng
Nếu WKWebView gây vấn đề hiệu năng với sách dài hoặc cầu nối JS↔Swift rắc rối: chuyển phần hiển thị sang `UITextView`/`TextKit 2` native, parse EPUB bằng `ZIPFoundation` + `XMLParser`. Mất tính linh hoạt về dàn trang, nhưng `VolumeButtonHandler` giữ nguyên không phải sửa.

---

## 3. Đánh đổi đã chấp nhận (bạn cần biết trước)

1. **App sẽ chỉnh âm lượng của bạn.** Trong lúc đọc, âm lượng media bị giữ ở 50%. Không có cách nào khác để nút hoạt động ở 0% và 100%. Âm lượng cũ được lưu lại và trả về khi thoát app hoặc khi app vào nền.
2. **Không phân biệt được nguồn thay đổi.** Kéo thanh âm lượng trong Control Center, hoặc nút trên tai nghe, trông giống hệt một cú nhấn nút và sẽ chuyển trang. Phase 1 sẽ đo xem điều này phiền đến mức nào.
3. **Nút âm lượng chỉ hoạt động khi app đang mở ở foreground.** Không có chuyện đọc khi màn hình tắt.
4. **Không khẳng định ẩn được HUD âm lượng.** Đã làm đúng kỹ thuật thông dụng, nhưng phải nhìn màn hình iPhone thật mới biết.
5. **Không hứa 0 đồng vĩnh viễn.** 0 đồng với điều kiện: repo để public, và bạn chấp nhận ký lại app mỗi ~7 ngày. Nếu muốn khỏi ký lại → tài khoản Apple Developer 99 USD/năm. Đây là lựa chọn của bạn, không phải mặc định.
6. **Nguy cơ dự án không đạt yêu cầu bắt buộc.** Nếu Phase 1 cho thấy nút âm lượng không ổn định trên đúng máy và đúng phiên bản iOS của bạn, ta dừng, không xây tiếp EPUB reader. Đó là lý do POC làm trước.

---

## 4. Giả định đang dùng (cần bạn xác nhận)

- iPhone chạy **iOS 16 trở lên** → `IPHONEOS_DEPLOYMENT_TARGET = 16.0`. Nếu máy bạn cũ hơn, sửa trong `project.yml`.
- Bạn có một **Apple ID cá nhân** dùng được để ký app.
- Bạn có **cáp Lightning/USB-C** nối iPhone với PC (cần cho lần cài đầu bằng Sideloadly).
- Bạn chấp nhận **để repo ở chế độ public** trên GitHub để dùng macOS runner miễn phí.
- Chỉ hỗ trợ **iPhone, hướng dọc**. Chưa làm iPad, chưa làm xoay ngang.
