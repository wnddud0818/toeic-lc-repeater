#if DEBUG
import SwiftUI
#if targetEnvironment(simulator)
import Darwin
#endif

/// Exercises the real system picker and decoder without requiring model support.
struct AudioFilePickerSmokeView: View {
    @State private var showingPicker = false
    @State private var fixtureDirectory: URL?
    @State private var result = "선택 전"
    private let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    var body: some View {
        VStack(spacing: 24) {
            Button("음원 선택하기") { showingPicker = true }
                .accessibilityIdentifier("picker-smoke.open")
            Text(result).accessibilityIdentifier("picker-smoke.result")
        }
        .onAppear {
            #if targetEnvironment(simulator)
            guard CommandLine.arguments.contains("--prepare-picker-file") else { return }
            do {
                try cleanupFixture()
                // Publish a complete folder instead of relying on a cached Documents listing.
                let id = UUID().uuidString
                let folder = documents.appendingPathComponent(id, isDirectory: true)
                let source = documents.appendingPathComponent(fixtureName)
                let bytes: Data
                if let tone = NSDataAsset(name: "CloudPickerTone") {
                    bytes = tone.data
                } else {
                    bytes = try Data(contentsOf: source)
                }
                guard !bytes.isEmpty else { result = "빈 MP3"; return }
                let manager = FileManager.default
                let staging = manager.temporaryDirectory.appendingPathComponent(id, isDirectory: true)
                guard !manager.fileExists(atPath: folder.path), !manager.fileExists(atPath: staging.path) else {
                    throw CocoaError(.fileWriteFileExists)
                }
                UserDefaults.standard.set(id, forKey: fixtureKey)
                try manager.createDirectory(at: staging, withIntermediateDirectories: false)
                try bytes.write(to: staging.appendingPathComponent(fixtureName))
                // Let the Files provider observe the move before the system picker opens.
                var coordinationError: NSError?
                var moveError: Error?
                NSFileCoordinator().coordinate(writingItemAt: folder, options: [], error: &coordinationError) { target in
                    do { try manager.moveItem(at: staging, to: target) }
                    catch { moveError = error }
                }
                if let error = coordinationError ?? (moveError as NSError?) { throw error }
                guard try Data(contentsOf: folder.appendingPathComponent(fixtureName)) == bytes else {
                    try cleanupFixture()
                    result = "MP3 불일치"
                    return
                }
                if NSDataAsset(name: "CloudPickerTone") != nil {
                    // Files on recent simulators opens the container root even for a nested
                    // directoryURL. Expose the exact same fixture there without overwriting
                    // any existing file. Keep the original for identity-checked cleanup.
                    let visible = documents.appendingPathComponent("\(id) \(fixtureName)")
                    try manager.linkItem(at: folder.appendingPathComponent(fixtureName), to: visible)
                    fixtureDirectory = documents
                } else {
                    fixtureDirectory = folder
                }
                result = "MP3 준비 완료"
            } catch {
                try? cleanupFixture()
                result = error.localizedDescription
            }
            #endif
        }
        .background {
            AudioFilePicker(isPresented: $showingPicker, initialDirectory: fixtureDirectory ?? documents) { urls in
                guard let url = urls.first else {
                    #if targetEnvironment(simulator)
                    try? cleanupFixture()
                    #endif
                    return
                }
                Task { await verify(url) }
            }.frame(width: 0, height: 0)
        }
    }

    #if targetEnvironment(simulator)
    private let fixtureKey = "AudioFilePickerSmokeView.ownedFixtureUUID"
    private let fixtureName = "토익 회귀.mp3"

    private func cleanupFixture() throws {
        fixtureDirectory = nil
        let defaults = UserDefaults.standard
        guard let id = defaults.string(forKey: fixtureKey), UUID(uuidString: id)?.uuidString == id else {
            defaults.removeObject(forKey: fixtureKey)
            return
        }
        let visible = documents.appendingPathComponent("\(id) \(fixtureName)")
        let original = documents.appendingPathComponent(id).appendingPathComponent(fixtureName)
        var first = stat(), second = stat()
        if lstat(original.path, &first) == 0, lstat(visible.path, &second) == 0,
           first.st_dev == second.st_dev, first.st_ino == second.st_ino {
            try FileManager.default.removeItem(at: visible)
        }
        // A killed preparation can leave the UUID on either side of the move.
        for root in [FileManager.default.temporaryDirectory, documents] {
            let path = root.appendingPathComponent(id, isDirectory: false).path
            let fd = Darwin.open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
            guard fd >= 0 else {
                if errno == ENOENT || errno == ELOOP || errno == ENOTDIR { continue }
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            defer { Darwin.close(fd) }
            // Never recurse into a replacement directory or remove sibling files.
            if unlinkat(fd, fixtureName, 0) != 0 && errno != ENOENT && errno != EISDIR {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            if rmdir(path) != 0 && errno != ENOENT && errno != ENOTEMPTY {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
        }
        defaults.removeObject(forKey: fixtureKey)
    }
    #endif

    private func verify(_ url: URL) async {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {
            try? FileManager.default.removeItem(at: folder)
            #if targetEnvironment(simulator)
            try? cleanupFixture()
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
