import SwiftUI

struct PlayerView: View {
    let entry: LibraryEntry
    @EnvironmentObject private var library: LessonLibrary
    @EnvironmentObject private var player: RepeaterPlayer
    @State private var showingSentences = false
    @State private var trimming: Sentence?

    @State private var contentWidth: CGFloat = 0
    /// Lay out by the space actually available, never by device, idiom or orientation: iPhone Duo's
    /// inner display, iPad and Split View all resize this view live as the device folds or unfolds.
    private var sideBySide: Bool { contentWidth >= 720 }

    var body: some View {
        ScrollView {
            Group {
                if let sentence = player.currentSentence, player.lessonID == entry.id {
                    // One view tree for both arrangements: switching layouts (folding iPhone Duo,
                    // rotating an iPad) must not reset view state such as the card's revealed face.
                    let layout = sideBySide
                        ? AnyLayout(HStackLayout(alignment: .top, spacing: 28))
                        : AnyLayout(VStackLayout(spacing: 22))
                    layout {
                        VStack(spacing: 22) { listening(sentence) }.frame(maxWidth: .infinity)
                        VStack(spacing: 22) { practice(sentence) }.frame(width: sideBySide ? 340 : nil)
                    }
                    .frame(maxWidth: sideBySide ? 1100 : 640)
                } else {
                    ProgressView().padding(50)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { contentWidth = $0 }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(entry.lesson.title).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("문장 목록", systemImage: "list.bullet") { showingSentences = true }
            }
        }
        .onAppear { loadEntry() }
        .onChange(of: entry.lesson) { _, _ in
            let wasPlaying = player.isPlaying
            let keep = player.sentenceID
            let reloaded = player.load(entry, audioURL: library.audioURL(for: entry.id), savedSentence: keep)
            if reloaded && wasPlaying { player.play(sentenceID: keep) }
        }
        .sheet(isPresented: $showingSentences) {
            NavigationStack {
                List(player.visibleSentences) { sentence in
                    Button {
                        player.play(sentenceID: sentence.i)
                        showingSentences = false
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: player.sentenceID == sentence.i ? "speaker.wave.2.fill" : "circle")
                                .foregroundStyle(.tint).frame(width: 24)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(sentence.en).foregroundStyle(.primary)
                                if !sentence.ko.isEmpty { Text(sentence.ko).font(.caption).foregroundStyle(.secondary) }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .navigationTitle("문장 목록").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("완료") { showingSentences = false } } }
            }
        }
        .sheet(item: $trimming) { sentence in
            TrimView(sentence: sentence, lessonDuration: entry.lesson.duration) { start, end in
                try library.updateRange(in: entry.id, sentenceID: sentence.i, start: start, end: end)
            }
        }
    }

    @ViewBuilder
    private func listening(_ sentence: Sentence) -> some View {
        SentenceCard(sentence: sentence, language: entry.lesson.language, position: player.position,
                     count: player.visibleSentences.count)
            .id("\(entry.id.uuidString):\(sentence.i)")

        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(player.repetition)").font(.system(.largeTitle, design: .rounded).bold())
                Text("/ \(player.settings.repetitions == 0 ? "∞" : String(player.settings.repetitions))회")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(player.phase).font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
            ProgressView(value: player.progress)
                .tint(LessonTheme.mint)
                .accessibilityLabel("현재 문장 재생 진행률")
        }

        HStack(spacing: 22) {
            control("처음부터", symbol: "arrow.counterclockwise") { player.play(sentenceID: sentence.i) }
            control("이전 문장", symbol: "backward.end.fill", disabled: player.position == 0) { player.move(-1) }
            Button { player.toggle() } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.title).frame(width: 64, height: 64)
            }
            .buttonStyle(.borderedProminent).buttonBorderShape(.circle)
            .tint(LessonTheme.violet)
            .foregroundStyle(.white)
            .accessibilityLabel(player.isPlaying ? "일시정지" : "재생")
            control("다음 문장", symbol: "forward.end.fill",
                    disabled: player.position + 1 >= player.visibleSentences.count) { player.move(1) }
        }
    }

    @ViewBuilder
    private func practice(_ sentence: Sentence) -> some View {
        GroupBox {
            VStack(spacing: 8) {
                settingRow("반복 횟수") {
                    Picker("반복 횟수", selection: $player.settings.repetitions) {
                        ForEach([1, 3, 5, 10, 15, 20, 30, 50, 100], id: \.self) { Text("\($0)회").tag($0) }
                        Text("무한").tag(0)
                    }
                }
                settingRow("반복 사이 쉼") {
                    Picker("반복 사이 쉼", selection: $player.settings.gap) {
                        Text("없음").tag(0.0)
                        ForEach([0.3, 0.6, 1.0, 1.5, 2.0, 3.0], id: \.self) {
                            Text("\($0, specifier: "%g")초").tag($0)
                        }
                        Text("문장 길이만큼").tag(-1.0)
                    }
                }
                settingRow("속도") {
                    Picker("속도", selection: $player.settings.speed) {
                        ForEach([0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3], id: \.self) {
                            Text("\($0, specifier: "%.1f")×").tag($0)
                        }
                    }
                }
                Divider()
                Toggle("다 들으면 다음 문장으로", isOn: $player.settings.advance)
                Toggle("시험 안내 문장 건너뛰기", isOn: $player.settings.hideDirections)
            }
            .font(.subheadline)
        }

        HStack {
            Text("\(clock(sentence.start)) – \(clock(sentence.end))").monospacedDigit()
                .font(.caption).foregroundStyle(.secondary)
            Spacer()
            Button("구간 조절", systemImage: "slider.horizontal.3") { trimming = sentence }
                .font(.subheadline)
        }
    }

    private func loadEntry() {
        player.load(entry, audioURL: library.audioURL(for: entry.id), savedSentence: library.savedSentence(for: entry.id))
    }

    private func control(_ title: String, symbol: String, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.title3).frame(width: 36, height: 44) }
            .disabled(disabled).accessibilityLabel(title)
    }

    private func settingRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack { Text(title); Spacer(); content().labelsHidden().pickerStyle(.menu) }
    }
}

private struct SentenceCard: View {
    let sentence: Sentence
    let language: StudyLanguage
    let position: Int
    let count: Int
    @State private var face = Face.blurredEnglish

    private enum Face: Equatable {
        case blurredEnglish, english, korean

        var next: Self {
            switch self {
            case .blurredEnglish: return .english
            case .english: return .korean
            case .korean: return .blurredEnglish
            }
        }

        // `blurredEnglish`/`english` mean the hidden/shown source text, whatever its language.
        func hint(_ language: StudyLanguage) -> String {
            switch self {
            case .blurredEnglish: return "탭하면 \(language.name) 공개"
            case .english: return "탭하면 한국어"
            case .korean: return "탭하면 \(language.name) 가리기"
            }
        }

        func accessibilityLabel(_ language: StudyLanguage) -> String {
            switch self {
            case .blurredEnglish: return "\(language.name)가 가려진 문장. 탭하면 \(language.name) 공개"
            case .english: return "\(language.name) 문장. 탭하면 한국어"
            case .korean: return "한국어 문장. 탭하면 \(language.name) 가리기"
            }
        }
    }

    private var text: String {
        face == .korean ? (sentence.ko.isEmpty ? "번역이 아직 없어요" : sentence.ko) : sentence.en
    }

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) { face = face.next }
        } label: {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("\(position + 1) / \(count)")
                    Spacer()
                    Text(face == .korean ? "KO" : language.badge).fontWeight(.bold)
                }
                .font(.caption).foregroundStyle(.secondary)
                Text(text)
                    .font(.title2.weight(.semibold)).foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    .blur(radius: face == .blurredEnglish ? 8 : 0)
                HStack {
                    if sentence.kind == "direction" { Text("시험 안내").foregroundStyle(.orange) }
                    Spacer()
                    Text(face.hint(language))
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
            .background(face == .korean ? LessonTheme.mint.opacity(0.10) : Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(face.accessibilityLabel(language))
        .accessibilityValue(face == .blurredEnglish ? "" : text)
    }
}

private func clock(_ seconds: Double) -> String {
    String(format: "%d:%04.1f", Int(seconds / 60), seconds.truncatingRemainder(dividingBy: 60))
}

private struct TrimView: View {
    let sentence: Sentence
    let lessonDuration: Double
    let save: (Double, Double) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var start: Double
    @State private var end: Double
    @State private var error: String?

    init(sentence: Sentence, lessonDuration: Double, save: @escaping (Double, Double) throws -> Void) {
        self.sentence = sentence
        self.lessonDuration = lessonDuration
        self.save = save
        let span = min(0.1, lessonDuration)
        let initialStart = min(sentence.start, max(0, lessonDuration - span))
        _start = State(initialValue: initialStart)
        _end = State(initialValue: min(lessonDuration, max(sentence.end, initialStart + span)))
    }

    private var minimumSpan: Double { min(0.1, lessonDuration) }

    var body: some View {
        NavigationStack {
            Form {
                Section { Text(sentence.en) }
                Section("0.1초씩 조절") {
                    Stepper("시작 \(clock(start))", value: $start, in: max(0, end - 120)...max(0, end - minimumSpan), step: 0.1)
                    Stepper("끝 \(clock(end))", value: $end, in: (start + minimumSpan)...min(lessonDuration, start + 120), step: 0.1)
                }
                Section { Text("고친 구간은 아이폰에 저장돼요. PC의 레슨은 바뀌지 않아요.").font(.caption) }
                if let error { Section { Text(error).foregroundStyle(.red) } }
            }
            .navigationTitle("구간 조절").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        do { try save(start, end); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }
                }
            }
        }
    }
}
