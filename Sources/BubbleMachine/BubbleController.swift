import SwiftUI

final class BubbleController: ObservableObject {
    @Published var isBlowingBig = false
    @Published var isBlowingSmall = false
    @Published var bigBubbleProgress: CGFloat = 0 {
        didSet {
            if bigBubbleProgress > 1 { bigBubbleProgress = 1 }
            else if bigBubbleProgress < 0 { bigBubbleProgress = 0 }
        }
    }
    @Published var currentStyle: VisualStyle = .realistic
    @Published var isCrazyMode = false
    @Published var shouldSpawnSmall = false

    private let growthRate: CGFloat = 0.4  // per second
    let maxBigDiameter: CGFloat = 500

    func startBigBubble() {
        guard !isBlowingBig else { return }
        isBlowingBig = true
        bigBubbleProgress = 0.01
    }

    /// Returns the final progress value before reset
    func stopBigBubble() -> CGFloat {
        let final = bigBubbleProgress
        isBlowingBig = false
        bigBubbleProgress = 0
        return final
    }

    func startSmallBubbles() {
        isBlowingSmall = true
    }

    func stopSmallBubbles() {
        isBlowingSmall = false
    }

    func toggleStyle() {
        currentStyle = (currentStyle == .realistic) ? .cartoon : .realistic
    }

    func toggleCrazyMode() {
        isCrazyMode.toggle()
    }

    func tick(deltaTime: TimeInterval) {
        if isBlowingBig {
            bigBubbleProgress += CGFloat(deltaTime) * growthRate
            bigBubbleProgress = min(1.0, bigBubbleProgress)
        }
        // small bubble spawning is driven by the scene's timer;
        // shouldSpawnSmall is toggled by scene per-frame
    }
}
