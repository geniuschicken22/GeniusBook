import SwiftUI

struct POCReaderView: View {
    @StateObject private var model = POCReaderModel()
    @StateObject private var volume = VolumeButtonHandler()
    @State private var keepAlive = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            pageArea
            Divider()
            tapControls
            Divider()
            logArea
        }
        .overlay(alignment: .topLeading) {
            // Must be in the hierarchy for the HUD suppression + volume write to work.
            VolumeViewBridge(handler: volume)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
        .onAppear {
            volume.onPress = { direction in
                switch direction {
                case .down: model.next()      // BẮT BUỘC: Volume Down = trang tiếp
                case .up:   model.previous()  // BẮT BUỘC: Volume Up   = trang trước
                }
            }
            volume.onLog = { message in model.append(message) }
            volume.start()
        }
        .onDisappear { volume.stop() }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                Text("GeniusBook · POC nút âm lượng")
                    .font(.headline)
                Spacer()
                Circle()
                    .fill(volume.isRunning ? .green : .red)
                    .frame(width: 10, height: 10)
            }
            HStack {
                Text(model.pageLabel)
                Spacer()
                Text(String(format: "vol %.3f", volume.currentVolume))
                    .monospacedDigit()
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Toggle("Phát âm thanh im lặng (ép về media volume)", isOn: $keepAlive)
                .font(.caption)
                .onChange(of: keepAlive) { newValue in
                    volume.stop()
                    volume.usesSilentAudioKeepAlive = newValue
                    volume.start()
                }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private var pageArea: some View {
        ScrollView {
            Text(model.page)
                .font(.system(size: 17))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .frame(maxHeight: .infinity)
    }

    private var tapControls: some View {
        HStack(spacing: 12) {
            Button("← Back") { model.previous() }
                .buttonStyle(.bordered)
            Button("Next →") { model.next() }
                .buttonStyle(.borderedProminent)
            Spacer()
            Button("Xoá log") { model.clearLog() }
                .buttonStyle(.bordered)
                .font(.caption)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private var logArea: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Nhật ký sự kiện")
                .font(.caption.bold())
                .padding(.horizontal)
                .padding(.top, 8)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(model.log) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            Text(entry.timestamp)
                                .foregroundStyle(.secondary)
                            Text(entry.text)
                            Spacer(minLength: 0)
                        }
                        .font(.system(size: 11, design: .monospaced))
                    }
                }
                .padding(.horizontal)
            }
        }
        .frame(height: 220)
        .background(Color(.secondarySystemBackground))
    }
}
