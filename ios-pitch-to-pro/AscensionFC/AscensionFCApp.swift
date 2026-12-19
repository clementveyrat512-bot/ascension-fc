import SwiftUI

@main
struct AscensionFCApp: App {
    @State private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .onAppear { SoundManager.shared.startMenu() }
        }
    }
}
