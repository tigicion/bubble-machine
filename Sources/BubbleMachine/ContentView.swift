import SwiftUI
import SpriteKit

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
                // SpriteKit scene - full screen background.
                // Bubble popping is handled by scene's native UIKit touches.
                SpriteView(scene: scene, options: [.allowsTransparency])
                    .ignoresSafeArea()

                // Style toggle button - top right
                VStack {
                    HStack {
                        Spacer()
                        Button(action: {
                            controller.toggleStyle()
                            scene.clearAllBubbles()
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
                    // Crazy mode button - right edge, middle
                    HStack {
                        Spacer()
                        crazyModeButton
                            .padding(.trailing, 8)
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
        let pressGesture = DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard !controller.isBlowingBig else { return }
                controller.startBigBubble()

                // Spawn a tiny bubble that grows while held.
                let centerX = viewSize.width / 2 - 80
                scene.spawnBigBubble(
                    at: CGPoint(x: centerX, y: 200),
                    params: BubbleStyle.seedParams(style: controller.currentStyle),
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
            .simultaneousGesture(pressGesture)
    }

    // MARK: - Small Bubble Button (hold to rapid-fire small bubbles)

    private var smallBubbleButton: some View {
        let pressGesture = DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard !controller.isBlowingSmall else { return }
                controller.startSmallBubbles()
                // Instant feedback: spawn one visible bubble immediately
                let pos = CGPoint(x: viewSize.width / 2 + 80, y: 200)
                scene.spawnSmallBubble(at: pos, style: controller.currentStyle)
                soundManager.play(.smallPop, volume: 0.6)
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
            .simultaneousGesture(pressGesture)
    }

    // MARK: - Crazy Mode Button (tap to unleash massive bubbles from right edge)

    private var crazyModeButton: some View {
        Button(action: {
            controller.toggleCrazyMode()
        }) {
            ZStack {
                Circle()
                    .fill(controller.isCrazyMode
                        ? AnyShapeStyle(
                            LinearGradient(
                                colors: [.red, .orange, .yellow, .green, .blue, .purple],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                        : AnyShapeStyle(.ultraThinMaterial)
                    )
                    .frame(width: 60, height: 60)
                Image(systemName: controller.isCrazyMode
                    ? "sparkles"
                    : "sparkle")
                    .font(.title2)
                    .foregroundColor(controller.isCrazyMode ? .white : .primary)
                    .symbolEffect(.pulse, isActive: controller.isCrazyMode)
            }
        }
        .shadow(radius: controller.isCrazyMode ? 10 : 3)
    }
}
