import SwiftUI

@main
struct MLXChatApp: App {
    @StateObject private var store = ModelStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 980, minHeight: 640)
                .preferredColorScheme(.dark)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 1180, height: 760)
        .commands {
            // Remove the default "New Window" item — this app is single-window.
            CommandGroup(replacing: .newItem) {}
        }
    }
}
