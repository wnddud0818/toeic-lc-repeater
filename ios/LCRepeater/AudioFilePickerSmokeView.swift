#if DEBUG
import SwiftUI

/// Exercises the real system picker and decoder without requiring model support.
struct AudioFilePickerSmokeView: View {
    @State private var showingPicker = false
    @State private var result = "선택 전"
    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    var body: some View {
        VStack(spacing: 24) {
            Button("음원 선택하기") {
                #if targetEnvironment(simulator)
                let file = documents.appendingPathComponent("토익 회귀.mp3")
                if !FileManager.default.fileExists(atPath: file.path), let tone = NSDataAsset(name: "CloudPickerTone") {
                    do { try tone.data.write(to: file, options: .atomic) }
                    catch { result = error.localizedDescription; return }
                }
                #endif
                showingPicker = true
            }
                .accessibilityIdentifier("picker-smoke.open")
            Text(result).accessibilityIdentifier("picker-smoke.result")
        }
        .background {
            AudioFilePicker(isPresented: $showingPicker, initialDirectory: documents) { urls in
                guard let url = urls.first else { return }
                Task { await verify(url) }
            }.frame(width: 0, height: 0)
        }
    }

    private func verify(_ url: URL) async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let prepared = try await LocalAudioPreparer().prepare(source: url, folder: folder) { _ in }
            guard prepared.duration > 0 else { throw LocalLessonError.invalidAudio }
            result = "가져오기 확인: \(url.lastPathComponent)"
        } catch { result = "가져오기 오류: \(error.localizedDescription)" }
    }
}
#endif
