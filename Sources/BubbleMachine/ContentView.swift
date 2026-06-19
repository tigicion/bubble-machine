import SwiftUI
import SpriteKit

@available(macOS 12.0, *)
struct ContentView: View {
    @EnvironmentObject var controller: BubbleController

    /// Keep a single BubbleScene alive (not recreated each access like a computed property).
    @State private var scene: BubbleScene = {
        let s = BubbleScene()
        s.scaleMode = .resizeFill
        return s
    }()

    /// SoundManager is @MainActor; using @State preserves the reference across view updates.
    @State private var soundManager = SoundManager()

    /// Container size from GeometryReader, replaces deprecated UIScreen.main.bounds.
    @State private var viewSize: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // SpriteKit scene - full screen background
                SpriteView(scene: scene, options: [.allowsTransparency])
                    .ignoresSafeArea()

                // Style toggle button - top right
                VStack {
                    HStack {
                        Spacer()
                        Button(action: {
                            controller.toggleStyle()
                        }) {
                            Image(systemName: controller.currentStyle == .realistic
                                ? "eye" : "circle.fill")
                                .font(.title)
                                .padding(12)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                        }
                        .padding(.trailing, 20)
                        .padding(.top, 60)
                    }
                    Spacer()
                }

                // Bubble machine control buttons - bottom
                VStack {
                    Spacer()
                    HStack(spacing: 60) {
                        bigBubbleButton
                        smallBubbleButton
                    }
                    .padding(.bottom, 50)
                }
            }
            .onAppear {
                viewSize = geometry.size
                soundManager.preloadAll()
                scene.controller = controller
                scene.soundManager = soundManager
            }
        }
    }

    // MARK: - Big Bubble Button (long press to grow, release to launch)

    private var bigBubbleButton: some View {
        let longPress = LongPressGesture(minimumDuration: 0.05)
            .onChanged { _ in
                guard !controller.isBlowingBig else { return }
                controller.startBigBubble()

                // Spawn a tiny bubble that grows while held.
                let centerX = viewSize.width / 2 - 80
                scene.spawnBigBubble(
                    at: CGPoint(x: centerX, y: 200),
                    params: controller.currentStyle == .realistic
                        ? BubbleStyle.realisticParams(maxDiameter: 10)
                        : BubbleStyle.cartoonParams(maxDiameter: 10),
                    style: controller.currentStyle
                )
                soundManager.play(.blow, volume: 0.3)
            }
            .onEnded { _ in
                let progress = controller.stopBigBubble()
                scene.releaseBigBubble(progress: progress)
            }

        return Circle()
            .fill(
                LinearGradient(
                    colors: [.blue.opacity(0.7), .cyan.opacity(0.5)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            )
            .frame(width: 90, height: 90)
            .overlay(
                Image(systemName: "bubbles.and.sparkles")
                    .font(.title)
                    .foregroundColor(.white)
            )
            .shadow(radius: 5)
            .gesture(longPress)
    }

    // MARK: - Small Bubble Button (hold to rapid-fire small bubbles)

    private var smallBubbleButton: some View {
        let longPress = LongPressGesture(minimumDuration: 0.05)
            .onChanged { _ in
                guard !controller.isBlowingSmall else { return }
                controller.startSmallBubbles()
            }
            .onEnded { _ in
                controller.stopSmallBubbles()
            }

        return Circle()
            .fill(
                LinearGradient(
                    colors: [.pink.opacity(0.7), .purple.opacity(0.5)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            )
            .frame(width: 80, height: 80)
            .overlay(
                VStack(spacing: 0) {
                    Image(systemName: "circle.fill").font(.caption2)
                    Image(systemName: "circle.fill").font(.caption2)
                    Image(systemName: "circle.fill").font(.caption2)
                }
                .foregroundColor(.white.opacity(0.8))
            )
            .shadow(radius: 5)
            .gesture(longPress)
    }
}
