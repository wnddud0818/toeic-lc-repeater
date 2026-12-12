import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum LessonTheme {
    static let violet = Color(red: 0.36, green: 0.19, blue: 0.73)
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.79, green: 0.71, blue: 1, alpha: 1)
            : UIColor(red: 0.36, green: 0.19, blue: 0.73, alpha: 1)
    })
    static let mint = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.40, green: 0.94, blue: 0.79, alpha: 1)
            : UIColor(red: 0.00, green: 0.39, blue: 0.31, alpha: 1)
    })
}

extension UTType {
    static let lcrLesson = UTType(exportedAs: "com.firstghrn.lcrepeater.lesson", conformingTo: .data)
}

@main
@MainActor
struct LCRepeaterApp: App {
    @StateObject private var library = LessonLibrary()
    @StateObject private var player = RepeaterPlayer()

    var body: some Scene {
        WindowGroup {
            rootView
                .environmentObject(library)
                .environmentObject(player)
                .tint(LessonTheme.accent)
        }
    }

    @ViewBuilder private var rootView: some View {
        #if DEBUG
        if CommandLine.arguments.contains("--smoke-audio-picker") { AudioFilePickerSmokeView() }
        else { AppHomeView() }
        #else
        AppHomeView()
        #endif
    }
}
