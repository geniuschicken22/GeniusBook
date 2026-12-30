# GeniusBook — Checklist test trên iPhone thật (Phase 1)

> Mục đích: trả lời **một câu hỏi duy nhất** — nút âm lượng có chuyển trang được, đúng chiều, ổn định không?
> Nếu phần A không đạt, **dừng dự án ở đây**, không xây EPUB reader.

Ghi lại khi test:

- iPhone model: ______________
- Phiên bản iOS: ______________
- Ngày test: ______________
- Cài bằng (Sideloadly / AltStore / SideStore): ______________

---

## A. Điều kiện bắt buộc (phải PASS hết)

| # | Việc làm | Kỳ vọng | Kết quả |
|---|---|---|---|
| A1 | Mở app, nhìn chấm tròn góc phải trên | Màu xanh (handler đang chạy) | ☐ |
| A2 | Nhấn **Volume Down** 1 lần | Sang trang **tiếp theo**. Log hiện `Volume Down` | ☐ |
| A3 | Nhấn **Volume Up** 1 lần | Về trang **trước**. Log hiện `Volume Up` | ☐ |
| A4 | Lặp lại A2/A3 mười lần | Chiều nút **không bao giờ** đảo | ☐ |
| A5 | Bấm nút **Next →** và **← Back** trên màn hình | Chuyển trang đúng (đường dự phòng) | ☐ |

Nếu A2/A3 **ngược chiều**: báo lại, sửa 2 dòng trong `Sources/POCReaderView.swift` (phần `case .down` / `case .up`).

Nếu log **không hiện gì** khi nhấn nút: bật công tắc *"Phát âm thanh im lặng"* ở đầu màn hình rồi thử lại. Nếu bật lên mới chạy → nút đang điều khiển chuông chứ không phải media, và ta buộc phải giữ bản nhạc im lặng đó chạy nền.

---

## B. Các tình huống biên (ghi kết quả, chưa chắc PASS hết)

| # | Việc làm | Kỳ vọng | Kết quả |
|---|---|---|---|
| B1 | Vặn âm lượng xuống **0%** rồi nhấn Down | Vẫn chuyển trang (nhờ cơ chế kéo về 0.5) | ☐ |
| B2 | Vặn âm lượng lên **100%** rồi nhấn Up | Vẫn chuyển trang | ☐ |
| B3 | Nhấn **nhanh liên tiếp 5 lần** Volume Down | Chuyển đúng số trang, không nhảy cóc, không bỏ sót | ☐ |
| B4 | **Giữ** nút Down 2 giây | Ghi lại thực tế xảy ra (lặp liên tục? 1 lần?) | ☐ |
| B5 | **HUD âm lượng** có hiện lên không khi nhấn? | Mong muốn: không hiện | ☐ |
| B6 | Thoát app ra Home, kiểm tra âm lượng bằng nút | Âm lượng hoạt động bình thường, đã trả về mức cũ | ☐ |
| B7 | Quay lại app, nhấn nút âm lượng | Vẫn chuyển trang bình thường (kiểm tra lỗi stale iOS 18) | ☐ |
| B8 | Kéo thanh âm lượng trong **Control Center** | Ghi lại: có bị chuyển trang không? (dự kiến: có) | ☐ |
| B9 | Cắm **tai nghe / AirPods**, nhấn nút âm lượng trên tai nghe | Ghi lại hành vi | ☐ |
| B10 | Đang **nghe nhạc**, mở app, nhấn nút | Nhạc có bị tắt/ngắt không? (mong muốn: không) | ☐ |
| B11 | Bật **Chế độ máy bay**, dùng app | Chạy bình thường, hoàn toàn offline | ☐ |
| B12 | Khoá màn hình rồi mở lại | Handler tự chạy lại, không treo | ☐ |
| B13 | Để app chạy 10 phút rồi nhấn nút | Vẫn ăn, không bị "chết" handler | ☐ |

---

## C. Những điều KHÔNG được làm trong lúc test

- Không test trên simulator rồi kết luận. Simulator **không có nút âm lượng vật lý** — kết quả vô nghĩa.
- Không kết luận "chạy tốt" nếu mới thử mỗi A2/A3 một lần.

---

## D. Mẫu báo cáo gửi lại

```
iPhone:            (vd: iPhone 12, iOS 17.5.1)
Cài bằng:          Sideloadly
A1..A5:            PASS / FAIL (ghi rõ cái nào fail)
B1..B13:           ghi kết quả từng dòng
HUD âm lượng:      có hiện / không hiện
Công tắc im lặng:  cần bật / không cần
Nhận xét cảm giác: (có mượt không, có khó chịu không)
```
