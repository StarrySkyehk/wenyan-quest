import SwiftUI

@main
struct WenyanQuestApp: App {
    @State private var progress = ProgressStore.shared
    @State private var content = ContentLoader.shared

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environment(progress)
                .environment(content)
                .preferredColorScheme(resolvedColorScheme)
                .tint(Color(red: 0x58 / 255.0, green: 0xCC / 255.0, blue: 0x02 / 255.0))
        }
    }

    private var resolvedColorScheme: ColorScheme? {
        switch progress.themeMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
