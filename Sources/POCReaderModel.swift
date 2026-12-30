import Combine
import Foundation

struct LogEntry: Identifiable {
    let id = UUID()
    let at: Date
    let text: String

    var timestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: at)
    }
}

/// Phase 1 state: three dummy pages plus an event log, nothing EPUB-related yet.
@MainActor
final class POCReaderModel: ObservableObject {

    static let pages: [String] = [
        """
        TRANG 1 — Giới thiệu

        Đây là bản thử nghiệm (Proof of Concept) của GeniusBook.

        Mục đích duy nhất của bản này là kiểm chứng một điều: nút âm lượng vật lý \
        trên iPhone có chuyển trang được hay không, và chuyển đúng chiều hay không.

        Quy ước bắt buộc:
        • Volume Down  →  trang TIẾP THEO
        • Volume Up    →  trang TRƯỚC

        Nhấn thử nút âm lượng ngay bây giờ. Mọi sự kiện sẽ hiện trong nhật ký bên dưới.
        """,
        """
        TRANG 2 — Những gì cần quan sát

        Hãy thử lần lượt các tình huống sau và xem nhật ký:

        1. Nhấn chậm từng nhát, Down rồi Up.
        2. Nhấn thật nhanh liên tiếp 5 lần.
        3. Giữ nút khoảng 2 giây.
        4. Vặn âm lượng xuống 0% rồi nhấn Down.
        5. Vặn âm lượng lên 100% rồi nhấn Up.
        6. Mở Control Center và kéo thanh âm lượng.
        7. Thoát ra màn hình chính rồi quay lại app.

        Nếu chiều nút bị ngược ở bất kỳ tình huống nào, đó là lỗi cần sửa.
        """,
        """
        TRANG 3 — Kết thúc

        Nếu bạn đọc được trang này bằng nút âm lượng, điều kiện bắt buộc của dự án \
        đã đạt và chúng ta có thể đi tiếp sang phần đọc EPUB thật.

        Lưu ý quan trọng về hành vi:

        App đang chủ động giữ âm lượng media ở mức 50% trong lúc đọc, vì nếu để \
        âm lượng chạm 0% hoặc 100% thì iOS sẽ không báo thay đổi nào nữa và app \
        sẽ không nhận ra cú nhấn. Khi thoát app hoặc tắt chế độ này, âm lượng cũ \
        của bạn được trả lại.
        """
    ]

    @Published private(set) var pageIndex = 0
    @Published private(set) var log: [LogEntry] = []

    var page: String { Self.pages[pageIndex] }
    var pageLabel: String { "Trang \(pageIndex + 1)/\(Self.pages.count)" }

    func next() {
        guard pageIndex < Self.pages.count - 1 else {
            append("Đã ở trang cuối — không chuyển")
            return
        }
        pageIndex += 1
        append("→ NEXT, sang trang \(pageIndex + 1)")
    }

    func previous() {
        guard pageIndex > 0 else {
            append("Đã ở trang đầu — không chuyển")
            return
        }
        pageIndex -= 1
        append("← BACK, về trang \(pageIndex + 1)")
    }

    func append(_ text: String) {
        log.insert(LogEntry(at: Date(), text: text), at: 0)
        if log.count > 200 { log.removeLast(log.count - 200) }
    }

    func clearLog() {
        log.removeAll()
    }
}
