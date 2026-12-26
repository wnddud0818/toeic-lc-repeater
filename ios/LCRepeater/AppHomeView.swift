import SwiftUI
import Translation
import AVFoundation
import UniformTypeIdentifiers

@available(iOS 18, *)
private struct ImportedTranslationTask: View {
    @EnvironmentObject private var library: LessonLibrary
    let entry: LibraryEntry

    var body: some View {
        Color.clear.translationTask(AppleLessonTranslator.configuration(for: entry.lesson.language)) { session in
            await translate(session)
        }
    }

    @MainActor private func translate(_ session: TranslationSession) async {
        let id = entry.id
        defer { library.finishTranslation(id) }
        do {
            if let error = await AppleLessonTranslator.unsupportedError(for: entry.lesson.language) { throw error }
            try await session.prepareTranslation()
            _ = try await AppleLessonTranslator.translateMissing(in: entry.lesson, session: session) { draft in
                try Task.checkCancellation()
                guard let current = library.entry(for: id) else { throw CancellationError() }
                try library.updateLesson(id, LessonTranslation.mergeMissing(from: draft, into: current.lesson))
            }
        } catch {
            guard library.entry(for: id) != nil else { return }
            library.error = "‘\(entry.lesson.title)’ 레슨은 저장했지만 번역을 마치지 못했어요. 보관함에서 레슨을 길게 눌러 ‘빠진 문장 번역하기’를 선택하세요.\n\(error.localizedDescription)"
        }
    }
}

struct AppHomeView: View {
    @EnvironmentObject private var library: LessonLibrary
    @EnvironmentObject private var player: RepeaterPlayer
    @State private var browsingEmptyLibrary = false
    private var showingLibrary: Bool { !library.entries.isEmpty || browsingEmptyLibrary }
    @State private var showingDevice = false
    @State private var openLessonID: UUID?
    @State private var incomingAudio: URL?
    @State private var incomingError: String?
    @State private var incomingCopies: [URL] = []
    @State private var copyingAudio = false
    @State private var deviceBusy = false

    var body: some View {
        Group {
            if showingLibrary {
                LibraryView(openLessonID: openLessonID, onStart: {
                    openLessonID = nil
                    if library.entries.isEmpty {
                        browsingEmptyLibrary = false
                    } else {
                        showingDevice = true
                    }
                })
            } else {
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            Image(systemName: "headphones")
                                .font(.system(size: 48, weight: .medium)).foregroundStyle(.tint)
                                .padding(.top, 28).accessibilityHidden(true)
                            Text("어디에서 시작할까요?").font(.largeTitle.bold())
                            Text("영어·일본어를 듣고, 한 문장씩 내 속도로 반복해요.")
                                .foregroundStyle(.secondary)
                            choice("컴퓨터에서 불러오기", subtitle: "PC·Mac에서 준비한 .lrlesson 파일 가져오기",
                                   icon: "desktopcomputer.and.arrow.down") {
                                openLessonID = nil
                                browsingEmptyLibrary = library.entries.isEmpty
                            }
                            choice("기기에서 시작하기", subtitle: "영어·일본어 음원을 전사하고 한국어로 번역하기",
                                   icon: "iphone.gen3") { showingDevice = true }
                            Text("기기에서 시작하기는 iOS 26 이상과 전사 지원 기기가 필요해요.")
                                .font(.footnote).foregroundStyle(.secondary).padding(.top, 8)
                            Link("개인정보처리방침", destination: URL(string: "https://apps.wnddud.org/repeatplayer/privacy/")!)
                                .font(.footnote).frame(minHeight: 44)
                        }
                        .frame(maxWidth: 580, alignment: .leading)
                        .padding(24).frame(maxWidth: .infinity)
                    }
                    .navigationTitle("Repeat Player").navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        .sheet(isPresented: $showingDevice, onDismiss: {
            incomingAudio = nil
            deviceBusy = false
            for url in incomingCopies { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
            incomingCopies = []
        }) {
            if #available(iOS 26.0, *) {
                LocalLessonView(incomingAudio: $incomingAudio, incomingError: $incomingError,
                                onBusyChange: { deviceBusy = $0 }) { id in
                    openLessonID = id
                    showingDevice = false
                }
            } else {
                NavigationStack {
                    ContentUnavailableView("iOS 26 이상이 필요해요", systemImage: "iphone.badge.exclamationmark",
                        description: Text("기기에서 전사·번역하려면 iOS를 업데이트해 주세요. 컴퓨터에서 준비한 레슨은 지금도 가져올 수 있어요."))
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("닫기") { showingDevice = false } } }
                }
            }
        }
        .background {
            if #available(iOS 18, *), let id = library.translationQueue.first,
               let entry = library.entry(for: id) {
                ImportedTranslationTask(entry: entry).id(id)
            }
        }
        .onChange(of: library.entries.isEmpty) { _, empty in
            if !empty { browsingEmptyLibrary = false }
            else { openLessonID = nil }
        }
        .onOpenURL { url in
            guard url.isFileURL else { return }
            if !LessonArchive.isLessonFile(url) {
                openIncomingAudio(url)
                return
            }
            guard !showingDevice else {
                incomingError = "기기에서 만들기 화면을 닫은 뒤 레슨 파일을 다시 열어 주세요."
                return
            }
            browsingEmptyLibrary = library.entries.isEmpty
            Task { await library.importArchive(at: url) }
        }
        .overlay {
            if copyingAudio {
                ProgressView("음원을 가져오는 중이에요")
                    .padding(24).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
            }
        }
        .alert("알림", isPresented: Binding(get: {
            !showingDevice && (incomingError != nil || (!showingLibrary && library.error != nil))
        }, set: { if !$0 { incomingError = nil; library.error = nil } })) {
            Button("확인", role: .cancel) { incomingError = nil; library.error = nil }
        } message: { Text(incomingError ?? library.error ?? "") }
        .onChange(of: player.sentenceID) { _, value in
            library.savePosition(lessonID: player.lessonID, sentenceID: value)
        }
        .onChange(of: player.lessonID) { _, value in
            library.savePosition(lessonID: value, sentenceID: player.sentenceID)
        }
        .task {
            #if DEBUG
            if CommandLine.arguments.contains("--smoke-test") { browsingEmptyLibrary = library.entries.isEmpty }
            if CommandLine.arguments.contains("--smoke-device-screen") { showingDevice = true }
            if CommandLine.arguments.contains("--smoke-local-test") { await runLocalFixtureSmokeTest() }
            #endif
        }
    }

    private func openIncomingAudio(_ url: URL) {
        guard UTType(filenameExtension: url.pathExtension)?.conforms(to: .audio) == true else {
            incomingError = "MP3, M4A, WAV 등의 음원이나 .lrlesson 레슨 파일을 열어 주세요."
            return
        }
        guard !deviceBusy, !copyingAudio else {
            incomingError = "현재 음원을 처리하고 있어요. 작업을 완료하거나 취소한 뒤 다시 열어 주세요."
            return
        }
        guard #available(iOS 26.0, *) else { showingDevice = true; return }
        // Start external access in the URL callback, and hold it until the
        // provider-coordinated copy finishes. Model preparation can happen later.
        let accessed = url.startAccessingSecurityScopedResource()
        copyingAudio = true
        Task {
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
                copyingAudio = false
            }
            do {
                let copy = try await IncomingAudioFile().copy(source: url)
                incomingCopies.append(copy)
                incomingAudio = copy
                showingDevice = true
            } catch { incomingError = error.localizedDescription }
        }
    }

    private func choice(_ title: String, subtitle: String, icon: String,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.title2).frame(width: 36)
                    .foregroundStyle(LessonTheme.mint)
                VStack(alignment: .leading, spacing: 7) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(LessonTheme.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 20))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    #if DEBUG
    /// Tests real audio conversion/storage with deterministic text. No model inference is mocked as a success.
    private func runLocalFixtureSmokeTest() async {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let id = UUID()
        var staging: URL?
        var report: [String: Any] = ["source": "fixture", "created": false]
        do {
            guard let source = library.entries.first else { throw LessonError.invalidLesson }
            let folder = try library.localStagingArea(for: id)
            staging = folder
            let audio = try await LocalAudioPreparer().prepare(source: library.audioURL(for: source.id), folder: folder) { _ in }
            var sentences = try TranscriptSegmenter.sentences(from: [
                .init(text: "Hello, world.", start: 0.1, end: 0.8),
                .init(text: "Please try again.", start: 1.0, end: 1.8)
            ], duration: audio.duration)
            sentences[0].ko = "안녕하세요."
            sentences[1].ko = "다시 해 보세요."
            let lesson = Lesson(id: id.uuidString, title: "기기 처리 확인 레슨", duration: audio.duration,
                                created: Date().timeIntervalSince1970, sentences: sentences)
            let entry = try library.finishLocalLesson(lesson, id: id, staging: folder)
            staging = nil
            let file = try AVAudioFile(forReading: library.audioURL(for: entry.id))
            report["created"] = true
            report["sentences"] = entry.lesson.sentences.count
            report["sample_rate"] = Int(file.processingFormat.sampleRate)
            report["channels"] = Int(file.processingFormat.channelCount)
            report["frames"] = Int(file.length)
            // Position saving must work while the start screen, not LibraryView, is mounted.
            player.load(entry, audioURL: library.audioURL(for: entry.id), savedSentence: 2)
            if let error = player.error {
                throw NSError(domain: "LocalSmokePlayback", code: 1, userInfo: [NSLocalizedDescriptionKey: error])
            }
            for _ in 0..<20 {
                if library.savedSentence(for: entry.id) == 2 { break }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            report["saved_sentence"] = library.savedSentence(for: entry.id) ?? 0
            openLessonID = entry.id
        } catch {
            report["error"] = error.localizedDescription
            report["diagnostic"] = String(reflecting: error)
        }
        if let staging { try? FileManager.default.removeItem(at: staging) }
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        if let data = try? JSONSerialization.data(withJSONObject: report) {
            try? data.write(to: documents.appendingPathComponent("local-smoke-result.json"), options: .atomic)
        }
    }
    #endif
}
