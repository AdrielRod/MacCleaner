import SwiftUI

@main
struct MacCleanerApp: App {
    @StateObject private var devRoots = DevRootsStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(devRoots)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
