#if DEBUG
import SwiftUI
import UniformTypeIdentifiers

#if targetEnvironment(simulator)
private struct PickerSample: FileDocument {
    static let readableContentTypes: [UTType] = [.mp3]
    let data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = contents
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
#endif

/// Exercises the real system picker and decoder without requiring model support.
struct AudioFilePickerSmokeView: View {
    @State private var showingPicker = false
    @State private var fixtureDirectory: URL?
    @State private var result = "선택 전"
    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    #if targetEnvironment(simulator)
    @State private var exportedURL: URL?
    @State private var exporting = false
    @State private var sample: PickerSample?
    @State private var sampleName = "토익 회귀 " + UUID().uuidString
    #endif

    var body: some View {
        VStack(spacing: 24) {
            Button("음원 선택하기") { showingPicker = true }
                .accessibilityIdentifier("picker-smoke.open")
            Text(result).accessibilityIdentifier("picker-smoke.result")
        }
        #if targetEnvironment(simulator)
        .fileExporter(isPresented: $exporting, document: sample, contentType: .mp3,
                      defaultFilename: sampleName) { outcome in
            switch outcome {
            case .success(let url):
                exportedURL = url
                fixtureDirectory = url.deletingLastPathComponent()
                result = "MP3 준비 완료: \(sampleName)"
            case .failure(let error):
                result = error.localizedDescription
            }
        }
        .onAppear {
            guard CommandLine.arguments.contains("--prepare-picker-file"), sample == nil else { return }
            do {
                let source = documents.appendingPathComponent("토익 회귀.mp3")
                let bytes = try NSDataAsset(name: "CloudPickerTone")?.data ?? Data(contentsOf: source)
                guard !bytes.isEmpty else { result = "빈 MP3"; return }
                sample = PickerSample(data: bytes)
                exporting = true
            } catch { result = error.localizedDescription }
        }
        #endif
        .background {
            AudioFilePicker(isPresented: $showingPicker, initialDirectory: fixtureDirectory ?? documents) { urls in
                guard let url = urls.first else {
                    #if targetEnvironment(simulator)
                    cleanUpSample()
                    #endif
                    return
                }
                Task { await verify(url) }
            }.frame(width: 0, height: 0)
        }
    }

    #if targetEnvironment(simulator)
    private func cleanUpSample() {
        // Only remove the exact simulator export, never a file the user supplied.
        guard let url = exportedURL, url.lastPathComponent == sampleName + ".mp3",
              let sample else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) == sample.data.count,
              (try? Data(contentsOf: url)) == sample.data else { return }
        try? FileManager.default.removeItem(at: url)
        exportedURL = nil
    }
    #endif

    private func verify(_ url: URL) async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {
            try? FileManager.default.removeItem(at: folder)
            #if targetEnvironment(simulator)
            cleanUpSample()
            #endif
        }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let prepared = try await LocalAudioPreparer().prepare(source: url, folder: folder) { _ in }
            guard prepared.duration > 0 else { throw LocalLessonError.invalidAudio }
            result = "가져오기 확인: \(url.lastPathComponent)"
        } catch { result = "가져오기 오류: \(error.localizedDescription)" }
    }
}
#endif
