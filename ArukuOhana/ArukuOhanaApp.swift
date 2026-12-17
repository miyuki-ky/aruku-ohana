import SwiftUI

@main
struct ArukuOhanaApp: App {
    @StateObject private var bridge = GardenBridge()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            GardenView(bridge: bridge)
                .ignoresSafeArea()
                .background(Color("LaunchBackground").ignoresSafeArea())
                .onChange(of: scenePhase) { _, phase in
                    // アプリを開くたびに、最新の歩数を読み直す
                    if phase == .active { bridge.refreshSteps() }
                }
        }
    }
}
