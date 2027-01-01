import SwiftUI

struct MainTabView: View {
    @State private var selectedTab: Int = 0
    private var progress: ProgressStore { ProgressStore.shared }

    private let emeraldTint = Color(red: 0x58 / 255.0, green: 0xCC / 255.0, blue: 0x02 / 255.0)

    var body: some View {
        TabView(selection: $selectedTab) {
            QuestPathView()
                .tabItem {
                    Label("闖關".localizedScript(progress.scriptMode), systemImage: "map.fill")
                }
                .tag(0)

            TextsLibraryView()
                .tabItem {
                    Label("範文".localizedScript(progress.scriptMode), systemImage: "books.vertical.fill")
                }
                .tag(1)

            SpecialDrillsView()
                .tabItem {
                    Label("專項".localizedScript(progress.scriptMode), systemImage: "bolt.circle.fill")
                }
                .tag(2)

            ReviewView()
                .tabItem {
                    Label("溫習".localizedScript(progress.scriptMode), systemImage: "arrow.triangle.2.circlepath.circle.fill")
                }
                .tag(3)

            ProfileView()
                .tabItem {
                    Label("我的".localizedScript(progress.scriptMode), systemImage: "person.crop.circle.fill")
                }
                .tag(4)
        }
        .tint(emeraldTint)
    }
}
