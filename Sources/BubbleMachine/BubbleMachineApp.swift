import SwiftUI

@main
struct BubbleMachineApp: App {
    @StateObject private var controller = BubbleController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(controller)
        }
    }
}
