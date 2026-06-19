import SwiftUI

@main
@available(macOS 12.0, *)
struct BubbleMachineApp: App {
    @StateObject private var controller = BubbleController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(controller)
        }
    }
}
