# 吹泡泡机 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use subagent-driven-development (recommended) or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个给 2 岁小孩玩的 iPad 吹泡泡应用——底部两个按钮控制泡泡机（长按吹大泡泡、按住连发小泡泡），泡泡飘动可戳破，支持写实/卡通两种视觉风格。

**Architecture:** SwiftUI 管理 UI 层（按钮、手势、风格切换），SpriteKit 驱动泡泡场景（物理、渲染、粒子）。两者通过 `BubbleController`（ObservableObject）桥接。音效使用 AVAudioEngine 程序化生成，无需外部音频文件。

**Tech Stack:** Swift 6.2, SwiftUI, SpriteKit, AVFoundation, iOS 17.0+, Xcode 26.3

## Global Constraints

- 目标平台：iPad (iOS 原生)，iOS 17.0+
- 技术栈：SwiftUI + SpriteKit
- 音效：仅泡泡相关音效，无背景音乐，使用 AVAudioEngine 程序化生成
- 泡泡参数：大小、透明度、虹彩色相、高光强度、水平/垂直速度均有随机性
- 大泡泡最大直径约 200pt；小泡泡直径 30-80pt
- 同一时间只能吹一个大泡泡；小泡泡每秒 3-5 个
- 不计分，纯视觉反馈
- 不限：分数、关卡、菜单、iCloud、多语言

---

## File Structure

```
/Users/huaruoxu/DaoProject/game/
├── Package.swift
├── Sources/
│   └── BubbleMachine/
│       ├── BubbleMachineApp.swift       # @main App entry
│       ├── ContentView.swift            # Main SwiftUI layout
│       ├── BubbleController.swift       # ObservableObject bridge
│       ├── BubbleScene.swift            # SKScene - bubble world
│       ├── BubbleNode.swift             # Custom SKNode for one bubble
│       ├── BubbleStyle.swift            # Visual style definitions + random params
│       └── SoundManager.swift           # Programmatic sound generation
└── Tests/
    └── BubbleMachineTests/
        ├── BubbleControllerTests.swift
        └── BubbleStyleTests.swift
```

**Decomposition rationale:**
- `BubbleStyle` — 纯数据，定义两种风格的绘制参数，独立可测
- `SoundManager` — 纯音频，封装 AVAudioEngine 生成 4 种音效，独立
- `BubbleController` — 纯逻辑状态机，管理吹泡泡状态，独立可测
- `BubbleNode` — 单个泡泡的渲染+动画，依赖 BubbleStyle，可独立在场景中测试
- `BubbleScene` — SKScene 编排者，依赖 BubbleNode + BubbleController
- `ContentView` — SwiftUI 胶水层，组合 SpriteView + 按钮 + 手势
- `BubbleMachineApp` — 入口，注入 BubbleController

---

## Task 1: 项目脚手架

**Files:**
- Create: `Package.swift`
- Create: `Sources/BubbleMachine/BubbleMachineApp.swift`
- Create: `Sources/BubbleMachine/ContentView.swift` (stub)

**Interfaces:**
- Produces: `BubbleMachineApp` (App protocol, @main), `ContentView` (View stub)

- [ ] **Step 1: 创建 Package.swift**

```swift
// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "BubbleMachine",
    platforms: [.iOS("17.0")],
    products: [
        .executable(name: "BubbleMachine", targets: ["BubbleMachine"])
    ],
    targets: [
        .executableTarget(
            name: "BubbleMachine",
            path: "Sources/BubbleMachine"
        ),
        .testTarget(
            name: "BubbleMachineTests",
            dependencies: ["BubbleMachine"],
            path: "Tests/BubbleMachineTests"
        )
    ]
)
```

- [ ] **Step 2: 创建 BubbleMachineApp.swift**

```swift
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
```

- [ ] **Step 3: 创建 ContentView.swift (stub)**

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Bubble Machine")
            .font(.largeTitle)
    }
}
```

- [ ] **Step 4: 验证编译**

Run:
```bash
cd /Users/huaruoxu/DaoProject/game && swift build
```
Expected: 编译失败（BubbleController 尚未定义）——**允许失败**，只是为了确认 Package.swift 结构正确、能被 SwiftPM 解析。

- [ ] **Step 5: 创建测试文件桩**

```bash
mkdir -p Tests/BubbleMachineTests
```

创建 `Tests/BubbleMachineTests/BubbleControllerTests.swift`：
```swift
import XCTest
@testable import BubbleMachine

final class BubbleControllerTests: XCTestCase {
    func testInitialState() {
        let controller = BubbleController()
        XCTAssertFalse(controller.isBlowingBig)
        XCTAssertFalse(controller.isBlowingSmall)
    }
}
```

- [ ] **Step 6: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Package.swift Sources/ Tests/
git commit -m "feat: 项目脚手架 - Package.swift + App入口 + stub View"
```

---

## Task 2: BubbleStyle 模型

**Files:**
- Create: `Sources/BubbleMachine/BubbleStyle.swift`
- Create: `Tests/BubbleMachineTests/BubbleStyleTests.swift`

**Interfaces:**
- Produces:
  - `enum VisualStyle { case realistic, cartoon }`
  - `struct RandomBubbleParams` — `diameter: CGFloat`, `alpha: CGFloat`, `hueShift: CGFloat`, `highlightStrength: CGFloat`, `vx: CGFloat`, `vy: CGFloat`
  - `struct BubbleStyle` — static methods: `realisticParams(maxDiameter: CGFloat) -> RandomBubbleParams`, `cartoonParams(maxDiameter: CGFloat) -> RandomBubbleParams`

- [ ] **Step 1: 编写失败测试 — BubbleStyleTests.swift**

```swift
import XCTest
@testable import BubbleMachine

final class BubbleStyleTests: XCTestCase {
    func testRealisticParamsWithinBounds() {
        let params = BubbleStyle.realisticParams(maxDiameter: 80)
        XCTAssertGreaterThanOrEqual(params.diameter, 30)
        XCTAssertLessThanOrEqual(params.diameter, 80)
        XCTAssertGreaterThanOrEqual(params.alpha, 0.3)
        XCTAssertLessThanOrEqual(params.alpha, 0.7)
        XCTAssertGreaterThanOrEqual(params.hueShift, -0.1)
        XCTAssertLessThanOrEqual(params.hueShift, 0.1)
        XCTAssertGreaterThanOrEqual(params.highlightStrength, 0.5)
        XCTAssertLessThanOrEqual(params.highlightStrength, 1.0)
    }

    func testCartoonParamsWithinBounds() {
        let params = BubbleStyle.cartoonParams(maxDiameter: 200)
        XCTAssertGreaterThanOrEqual(params.diameter, 10)
        XCTAssertLessThanOrEqual(params.diameter, 200)
        // cartoon always fully opaque
        XCTAssertEqual(params.alpha, 1.0)
    }

    func testCartoonColorIsFromPalette() {
        let palette: Set<String> = ["pink", "blue", "green", "purple", "orange"]
        for _ in 0..<20 {
            let params = BubbleStyle.cartoonParams(maxDiameter: 80)
            XCTAssertTrue(palette.contains(params.colorName), "\(params.colorName) not in palette")
        }
    }

    func testRealisticSpeedRange() {
        for _ in 0..<20 {
            let params = BubbleStyle.realisticParams(maxDiameter: 80)
            XCTAssertGreaterThanOrEqual(params.vx, -30)
            XCTAssertLessThanOrEqual(params.vx, 30)
            XCTAssertGreaterThanOrEqual(params.vy, 30)
            XCTAssertLessThanOrEqual(params.vy, 80)
        }
    }
}
```

- [ ] **Step 2: 运行测试验证失败**

```bash
cd /Users/huaruoxu/DaoProject/game && swift test --filter BubbleStyleTests 2>&1 | tail -5
```
Expected: FAIL — `BubbleStyle` 未定义

- [ ] **Step 3: 实现 BubbleStyle.swift**

```swift
import CoreGraphics

enum VisualStyle {
    case realistic
    case cartoon
}

struct RandomBubbleParams {
    let diameter: CGFloat
    let alpha: CGFloat
    let hueShift: CGFloat
    let highlightStrength: CGFloat
    let vx: CGFloat
    let vy: CGFloat
    let colorName: String  // only meaningful for cartoon
}

enum BubbleStyle {
    static let cartoonColors: [(name: String, red: CGFloat, green: CGFloat, blue: CGFloat)] = [
        ("pink",   1.0, 0.4, 0.6),
        ("blue",   0.3, 0.7, 1.0),
        ("green",  0.3, 0.9, 0.5),
        ("purple", 0.7, 0.4, 1.0),
        ("orange", 1.0, 0.6, 0.2),
    ]

    static func realisticParams(maxDiameter: CGFloat) -> RandomBubbleParams {
        let minD: CGFloat = maxDiameter <= 80 ? 30 : 10
        return RandomBubbleParams(
            diameter: CGFloat.random(in: minD...maxDiameter),
            alpha: CGFloat.random(in: 0.3...0.7),
            hueShift: CGFloat.random(in: -0.1...0.1),
            highlightStrength: CGFloat.random(in: 0.5...1.0),
            vx: CGFloat.random(in: -30...30),
            vy: CGFloat.random(in: 30...80),
            colorName: ""
        )
    }

    static func cartoonParams(maxDiameter: CGFloat) -> RandomBubbleParams {
        let minD: CGFloat = maxDiameter <= 80 ? 30 : 10
        let color = cartoonColors.randomElement()!
        return RandomBubbleParams(
            diameter: CGFloat.random(in: minD...maxDiameter),
            alpha: 1.0,
            hueShift: 0,
            highlightStrength: 0.8,
            vx: CGFloat.random(in: -30...30),
            vy: CGFloat.random(in: 30...80),
            colorName: color.name
        )
    }

    static func cartoonColor(named name: String) -> (red: CGFloat, green: CGFloat, blue: CGFloat)? {
        guard let c = cartoonColors.first(where: { $0.name == name }) else { return nil }
        return (c.red, c.green, c.blue)
    }
}
```

- [ ] **Step 4: 运行测试验证通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift test --filter BubbleStyleTests 2>&1 | tail -5
```
Expected: PASS — 所有 4 个测试通过

- [ ] **Step 5: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/BubbleStyle.swift Tests/BubbleMachineTests/BubbleStyleTests.swift
git commit -m "feat: BubbleStyle - 写实/卡通两种视觉风格参数模型"
```

---

## Task 3: SoundManager

**Files:**
- Create: `Sources/BubbleMachine/SoundManager.swift`

**Interfaces:**
- Produces:
  - `enum BubbleSound { case blow, release, pop, smallPop }`
  - `class SoundManager` — `func play(_ sound: BubbleSound, volume: Float)`, `func preloadAll()`

**Design note:** 使用 AVAudioEngine 程序化生成短音效——4 种不同频率/时长的正弦波组合。避免依赖外部音频文件。

- [ ] **Step 1: 创建 SoundManager.swift**

```swift
import AVFoundation

enum BubbleSound {
    case blow       // 轻柔"呼~"声
    case release    // 短促"啵"
    case pop        // 清脆破裂
    case smallPop   // 小泡泡连发"啵啵"
}

final class SoundManager {
    private let engine = AVAudioEngine()
    private var buffers: [BubbleSound: AVAudioPCMBuffer] = [:]

    func preloadAll() {
        buffers[.blow] = generateTone(frequency: 220, duration: 0.5, waveform: .sine, fadeIn: 0.1)
        buffers[.release] = generateTone(frequency: 440, duration: 0.08, waveform: .sine, fadeIn: 0)
        buffers[.pop] = generatePop()
        buffers[.smallPop] = generateTone(frequency: 600, duration: 0.04, waveform: .sine, fadeIn: 0)
    }

    func play(_ sound: BubbleSound, volume: Float = 1.0) {
        guard let buffer = buffers[sound] else { return }
        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()

        // auto-detach after playback
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(buffer.frameLength) / buffer.format.sampleRate + 0.1) {
            self.engine.detach(player)
        }
    }

    // MARK: - Tone generation

    private enum Waveform { case sine }

    private func generateTone(frequency: Float, duration: TimeInterval, waveform: Waveform, fadeIn: TimeInterval) -> AVAudioPCMBuffer {
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let data = buffer.floatChannelData![0]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            var sample: Float
            switch waveform {
            case .sine:
                sample = sin(2.0 * .pi * Double(frequency) * t)
            }
            // fade-in
            if t < fadeIn {
                sample *= Float(t / fadeIn)
            }
            // fade-out (last 10%)
            let fadeOutStart = duration * 0.9
            if t > fadeOutStart {
                sample *= Float(1.0 - (t - fadeOutStart) / (duration - fadeOutStart))
            }
            data[i] = sample * 0.3
        }
        return buffer
    }

    private func generatePop() -> AVAudioPCMBuffer {
        // 清脆破裂声：高频短脉冲 + 噪声衰减
        let sampleRate: Double = 44100
        let duration: TimeInterval = 0.15
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let data = buffer.floatChannelData![0]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let envelope = exp(-t * 30.0)  // fast decay
            let tone = sin(2.0 * .pi * 1200.0 * t)
            let noise = Float.random(in: -1...1) * 0.3
            data[i] = Float(tone * 0.4 + noise) * Float(envelope) * 0.3
        }
        return buffer
    }
}
```

- [ ] **Step 2: 确认编译通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift build 2>&1 | tail -3
```
Expected: 编译成功（允许有 BubbleController 未定义的 warning）

- [ ] **Step 3: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/SoundManager.swift
git commit -m "feat: SoundManager - 程序化生成 4 种泡泡音效"
```

---

## Task 4: BubbleController 状态机

**Files:**
- Create: `Sources/BubbleMachine/BubbleController.swift`
- Modify: `Tests/BubbleMachineTests/BubbleControllerTests.swift` (replace stub)

**Interfaces:**
- Consumes: (none — pure logic)
- Produces:
  - `class BubbleController: ObservableObject`
  - `@Published var isBlowingBig: Bool`
  - `@Published var isBlowingSmall: Bool`
  - `@Published var bigBubbleProgress: CGFloat` (0...1, 增长进度)
  - `@Published var currentStyle: VisualStyle`
  - `func startBigBubble()`, `func stopBigBubble() -> CGFloat` (返回最终进度)
  - `func startSmallBubbles()`, `func stopSmallBubbles()`
  - `func toggleStyle()`
  - `var shouldSpawnSmall: Bool` (每帧检查，重置为 false)

- [ ] **Step 1: 替换测试文件为完整版**

`Tests/BubbleMachineTests/BubbleControllerTests.swift`:
```swift
import XCTest
@testable import BubbleMachine

final class BubbleControllerTests: XCTestCase {
    func testInitialState() {
        let ctrl = BubbleController()
        XCTAssertFalse(ctrl.isBlowingBig)
        XCTAssertFalse(ctrl.isBlowingSmall)
        XCTAssertEqual(ctrl.bigBubbleProgress, 0)
        XCTAssertEqual(ctrl.currentStyle, .realistic)
    }

    func testStartBigBubbleSetsState() {
        let ctrl = BubbleController()
        ctrl.startBigBubble()
        XCTAssertTrue(ctrl.isBlowingBig)
        XCTAssertFalse(ctrl.isBlowingSmall)
    }

    func testStopBigBubbleReturnsProgressAndResets() {
        let ctrl = BubbleController()
        ctrl.startBigBubble()
        // simulate growth
        ctrl.bigBubbleProgress = 0.7
        let result = ctrl.stopBigBubble()
        XCTAssertEqual(result, 0.7)
        XCTAssertFalse(ctrl.isBlowingBig)
        XCTAssertEqual(ctrl.bigBubbleProgress, 0)
    }

    func testCannotStartBigWhileAlreadyBlowing() {
        let ctrl = BubbleController()
        ctrl.startBigBubble()
        ctrl.bigBubbleProgress = 0.5
        // second call should be no-op
        ctrl.startBigBubble()
        XCTAssertEqual(ctrl.bigBubbleProgress, 0.5)
    }

    func testSmallBubbleState() {
        let ctrl = BubbleController()
        ctrl.startSmallBubbles()
        XCTAssertTrue(ctrl.isBlowingSmall)
        XCTAssertFalse(ctrl.shouldSpawnSmall)

        ctrl.shouldSpawnSmall = true  // simulates scene setting flag
        // check flag is settable
        XCTAssertTrue(ctrl.shouldSpawnSmall)

        ctrl.stopSmallBubbles()
        XCTAssertFalse(ctrl.isBlowingSmall)
    }

    func testToggleStyle() {
        let ctrl = BubbleController()
        XCTAssertEqual(ctrl.currentStyle, .realistic)
        ctrl.toggleStyle()
        XCTAssertEqual(ctrl.currentStyle, .cartoon)
        ctrl.toggleStyle()
        XCTAssertEqual(ctrl.currentStyle, .realistic)
    }

    func testGrowthProgressClamped() {
        let ctrl = BubbleController()
        ctrl.startBigBubble()
        // progress can be set externally by scene's update loop
        ctrl.bigBubbleProgress = 1.5
        XCTAssertEqual(ctrl.bigBubbleProgress, 1.0)  // clamped
        ctrl.bigBubbleProgress = -0.2
        XCTAssertEqual(ctrl.bigBubbleProgress, 0.0)  // clamped
    }
}
```

- [ ] **Step 2: 运行测试验证失败**

```bash
cd /Users/huaruoxu/DaoProject/game && swift test --filter BubbleControllerTests 2>&1 | tail -5
```
Expected: FAIL — `BubbleController` 未定义

- [ ] **Step 3: 实现 BubbleController.swift**

```swift
import SwiftUI

final class BubbleController: ObservableObject {
    @Published var isBlowingBig = false
    @Published var isBlowingSmall = false
    @Published var bigBubbleProgress: CGFloat = 0 {
        didSet {
            bigBubbleProgress = min(1.0, max(0.0, bigBubbleProgress))
        }
    }
    @Published var currentStyle: VisualStyle = .realistic
    @Published var shouldSpawnSmall = false

    private let growthRate: CGFloat = 0.4  // per second
    let maxBigDiameter: CGFloat = 200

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

    func tick(deltaTime: TimeInterval) {
        if isBlowingBig {
            bigBubbleProgress += CGFloat(deltaTime) * growthRate
            bigBubbleProgress = min(1.0, bigBubbleProgress)
        }
        // small bubble spawning is driven by the scene's timer;
        // shouldSpawnSmall is toggled by scene per-frame
    }
}
```

- [ ] **Step 4: 运行测试验证通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift test --filter BubbleControllerTests 2>&1 | tail -5
```
Expected: PASS — 7 个测试通过

- [ ] **Step 5: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/BubbleController.swift Tests/BubbleMachineTests/BubbleControllerTests.swift
git commit -m "feat: BubbleController - 吹泡泡状态机+TDD测试"
```

---

## Task 5: BubbleNode 渲染

**Files:**
- Create: `Sources/BubbleMachine/BubbleNode.swift`

**Interfaces:**
- Consumes: `BubbleStyle`, `RandomBubbleParams`, `VisualStyle`
- Produces:
  - `class BubbleNode: SKNode`
  - `init(params: RandomBubbleParams, style: VisualStyle)`
  - `func updateTexture(for style: VisualStyle)` — 切换风格时重绘
  - `func updateGrowth(progress: CGFloat, maxDiameter: CGFloat)` — 调整大小
  - `func pop(completion: @escaping () -> Void)` — 爆开动画

**Design note:** 使用 `UIGraphicsImageRenderer` 绘制泡泡纹理（避免 emoji 字体问题），生成 `SKTexture` 赋给 `SKSpriteNode`。

- [ ] **Step 1: 创建 BubbleNode.swift**

```swift
import SpriteKit

final class BubbleNode: SKNode {
    private let sprite: SKSpriteNode
    private let params: RandomBubbleParams
    private var currentStyle: VisualStyle

    var diameter: CGFloat { params.diameter }

    init(params: RandomBubbleParams, style: VisualStyle) {
        self.params = params
        self.currentStyle = style
        let texture = SKTexture(image: BubbleNode.renderBubble(params: params, style: style))
        self.sprite = SKSpriteNode(texture: texture)
        super.init()
        self.sprite.size = CGSize(width: params.diameter, height: params.diameter)
        addChild(sprite)
        self.name = "bubble"
    }

    required init?(coder aDecoder: NSCoder) { fatalError() }

    // MARK: - Texture rendering

    static func renderBubble(params: RandomBubbleParams, style: VisualStyle) -> UIImage {
        let size = CGSize(width: params.diameter, height: params.diameter)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let rect = CGRect(origin: .zero, size: size)
            switch style {
            case .realistic:
                drawRealistic(in: ctx.cgContext, rect: rect, params: params)
            case .cartoon:
                drawCartoon(in: ctx.cgContext, rect: rect, params: params)
            }
        }
    }

    private static func drawRealistic(in cg: CGContext, rect: CGRect, params: RandomBubbleParams) {
        let cx = rect.midX, cy = rect.midY, r = rect.width / 2
        let baseAlpha = params.alpha

        // 1. Base radial gradient (white center → light blue edge)
        let colors = [
            UIColor(white: 1.0, alpha: baseAlpha * 0.3).cgColor,
            UIColor(red: 0.6, green: 0.85, blue: 1.0, alpha: baseAlpha * 0.5).cgColor,
            UIColor(red: 0.4, green: 0.7, blue: 1.0, alpha: baseAlpha * 0.6).cgColor,
        ] as CFArray
        let locations: [CGFloat] = [0.0, 0.6, 1.0]
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
            cg.drawRadialGradient(gradient,
                startCenter: CGPoint(x: cx - r*0.15, y: cy - r*0.15), startRadius: r * 0.05,
                endCenter: CGPoint(x: cx, y: cy), endRadius: r,
                options: [])
        }

        // 2. Iridescent rainbow overlay
        let hue = 0.55 + params.hueShift  // base cyan, slight shift
        let iridescentColors = stride(from: 0.0, through: 1.0, by: 0.1).map { t -> CGColor in
            UIColor(hue: hue + t * 0.15, saturation: 0.5, brightness: 1.0, alpha: baseAlpha * 0.15).cgColor
        }
        if let iriGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: iridescentColors as CFArray, locations: nil) {
            cg.saveGState()
            cg.clip(to: rect.insetBy(dx: 2, dy: 2), mask: bubbleMask(rect: rect))
            cg.drawLinearGradient(iriGrad,
                start: CGPoint(x: rect.minX, y: cy), end: CGPoint(x: rect.maxX, y: cy), options: [])
            cg.restoreGState()
        }

        // 3. Rim light (thin white ring at edge)
        cg.setStrokeColor(UIColor(white: 1.0, alpha: baseAlpha * params.highlightStrength * 0.4).cgColor)
        cg.setLineWidth(2)
        cg.strokeEllipse(in: rect.insetBy(dx: 1, dy: 1))

        // 4. Specular highlight (white ellipse at top-left)
        let highlightRect = CGRect(
            x: cx - r * 0.35, y: cy - r * 0.65,
            width: r * 0.5, height: r * 0.35
        )
        let highlightPath = UIBezierPath(ovalIn: highlightRect)
        cg.setFillColor(UIColor(white: 1.0, alpha: baseAlpha * params.highlightStrength * 0.6).cgColor)
        cg.addPath(highlightPath.cgPath)
        cg.fillPath()
    }

    private static func drawCartoon(in cg: CGContext, rect: CGRect, params: RandomBubbleParams) {
        let r = rect.width / 2
        let cx = rect.midX, cy = rect.midY
        guard let (red, green, blue) = BubbleStyle.cartoonColor(named: params.colorName) else { return }

        // 1. Filled circle with slight transparency
        cg.setFillColor(UIColor(red: red, green: green, blue: blue, alpha: 0.85).cgColor)
        cg.fillEllipse(in: rect)

        // 2. Edge stroke
        cg.setStrokeColor(UIColor(white: 0.2, alpha: 0.5).cgColor)
        cg.setLineWidth(2.5)
        cg.strokeEllipse(in: rect.insetBy(dx: 1.25, dy: 1.25))

        // 3. White highlight dot (top-left)
        let dotR = r * 0.2
        let dotRect = CGRect(x: cx - r * 0.4 - dotR, y: cy - r * 0.5 - dotR, width: dotR * 2, height: dotR * 2)
        cg.setFillColor(UIColor.white.cgColor)
        cg.fillEllipse(in: dotRect)
    }

    private static func bubbleMask(rect: CGRect) -> CGImage {
        UIGraphicsImageRenderer(size: rect.size).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: rect.size))
        }.cgImage!
    }

    // MARK: - Updates

    func updateTexture(for style: VisualStyle) {
        guard style != currentStyle else { return }
        currentStyle = style
        let texture = SKTexture(image: Self.renderBubble(params: params, style: style))
        sprite.texture = texture
    }

    func updateGrowth(progress: CGFloat, maxDiameter: CGFloat) {
        let size = max(params.diameter, maxDiameter * progress)
        let texture = SKTexture(image: Self.renderBubble(
            params: RandomBubbleParams(
                diameter: size, alpha: params.alpha, hueShift: params.hueShift,
                highlightStrength: params.highlightStrength, vx: params.vx, vy: params.vy, colorName: params.colorName
            ),
            style: currentStyle
        ))
        sprite.texture = texture
        sprite.size = CGSize(width: size, height: size)
    }

    func pop(completion: @escaping () -> Void) {
        let scaleDown = SKAction.scale(to: 0, duration: 0.15)
        scaleDown.timingMode = .easeIn
        let remove = SKAction.removeFromParent()
        let done = SKAction.run { completion() }
        run(SKAction.sequence([scaleDown, remove, done]))
    }
}
```

- [ ] **Step 2: 确认编译通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift build 2>&1 | tail -3
```
Expected: 编译成功

- [ ] **Step 3: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/BubbleNode.swift
git commit -m "feat: BubbleNode - 写实/卡通泡泡渲染(程序化纹理)"
```

---

## Task 6: BubbleScene

**Files:**
- Create: `Sources/BubbleMachine/BubbleScene.swift`

**Interfaces:**
- Consumes: `BubbleController`, `BubbleNode`, `SoundManager`, `BubbleStyle`
- Produces:
  - `class BubbleScene: SKScene`
  - `var controller: BubbleController?`
  - `var soundManager: SoundManager?`

**Behavior:**
- 渐变背景（浅蓝→浅粉）
- 无重力物理世界，边缘反弹
- `update` 循环：增长大泡泡、清理出屏泡泡、产生小泡泡
- `touchesBegan`：检测戳破泡泡
- 大泡泡增长期间在固定位置（底部泡泡机上方）显示；松手后赋予速度飞走

- [ ] **Step 1: 创建 BubbleScene.swift**

```swift
import SpriteKit

final class BubbleScene: SKScene {
    weak var controller: BubbleController?
    var soundManager: SoundManager?

    private var bigBubble: BubbleNode?
    private var smallSpawnTimer: TimeInterval = 0
    private let smallSpawnInterval: TimeInterval = 1.0 / 4.0  // 每秒4个

    // MARK: - Setup

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        physicsWorld.gravity = .zero
        setupBackground()
    }

    private func setupBackground() {
        let gradient = SKSpriteNode(texture: SKTexture(image: renderGradient(size: size)))
        gradient.position = CGPoint(x: size.width / 2, y: size.height / 2)
        gradient.zPosition = -10
        addChild(gradient)
    }

    private func renderGradient(size: CGSize) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [
                UIColor(red: 0.7, green: 0.85, blue: 1.0, alpha: 1.0).cgColor,
                UIColor(red: 1.0, green: 0.75, blue: 0.85, alpha: 1.0).cgColor,
            ] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            ctx.cgContext.drawLinearGradient(gradient,
                start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: size.height), options: [])
        }
    }

    // MARK: - Bubble spawning

    func spawnBigBubble(at position: CGPoint, params: RandomBubbleParams, style: VisualStyle) {
        bigBubble?.removeFromParent()
        let node = BubbleNode(params: params, style: style)
        node.position = position
        addChild(node)
        bigBubble = node
    }

    func releaseBigBubble(progress: CGFloat) {
        guard let bubble = bigBubble, let ctrl = controller else { return }
        bubble.updateGrowth(progress: progress, maxDiameter: ctrl.maxBigDiameter)

        // Apply random velocity
        let body = SKPhysicsBody(circleOfRadius: bubble.diameter / 2)
        body.affectedByGravity = false
        body.linearDamping = 0
        body.friction = 0
        body.restitution = 0.8
        body.velocity = CGVector(
            dx: CGFloat.random(in: -30...30),
            dy: CGFloat.random(in: 40...70)
        )
        body.categoryBitMask = 1
        body.contactTestBitMask = 0
        bubble.physicsBody = body
        bigBubble = nil

        soundManager?.play(.release, volume: 1.0)
    }

    func spawnSmallBubble(at position: CGPoint, style: VisualStyle) {
        let params = (style == .realistic)
            ? BubbleStyle.realisticParams(maxDiameter: 80)
            : BubbleStyle.cartoonParams(maxDiameter: 80)
        let node = BubbleNode(params: params, style: style)
        node.position = position
        addChild(node)

        let body = SKPhysicsBody(circleOfRadius: node.diameter / 2)
        body.affectedByGravity = false
        body.linearDamping = 0
        body.friction = 0
        body.restitution = 0.8
        body.velocity = CGVector(dx: params.vx, dy: params.vy)
        body.categoryBitMask = 1
        body.contactTestBitMask = 0
        node.physicsBody = body

        soundManager?.play(.smallPop, volume: 0.6)
    }

    // MARK: - Update loop

    override func update(_ currentTime: TimeInterval) {
        guard let ctrl = controller else { return }

        ctrl.tick(deltaTime: 1.0 / 60.0)  // approximate

        // Big bubble growth
        if ctrl.isBlowingBig, let bubble = bigBubble {
            bubble.updateGrowth(progress: ctrl.bigBubbleProgress, maxDiameter: ctrl.maxBigDiameter)
        }

        // Small bubble spawning
        if ctrl.isBlowingSmall {
            smallSpawnTimer += 1.0 / 60.0
            while smallSpawnTimer >= smallSpawnInterval {
                smallSpawnTimer -= smallSpawnInterval
                let pos = CGPoint(x: CGFloat.random(in: 60...size.width - 60), y: 120)
                spawnSmallBubble(at: pos, style: ctrl.currentStyle)
            }
        } else {
            smallSpawnTimer = 0
        }

        // Cleanup off-screen bubbles
        for node in children where node.name == "bubble" && node.position.y > size.height + 50 {
            node.removeFromParent()
        }

        // Edge bouncing for all bubbles
        for node in children where node.name == "bubble" {
            guard let body = node.physicsBody else { continue }
            if node.position.x < 20 && body.velocity.dx < 0 {
                body.velocity.dx = abs(body.velocity.dx)
            }
            if node.position.x > size.width - 20 && body.velocity.dx > 0 {
                body.velocity.dx = -abs(body.velocity.dx)
            }
        }
    }

    // MARK: - Touch

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        let hit = nodes(at: location).first { $0.name == "bubble" } as? BubbleNode
            ?? (nodes(at: location).first(where: { $0.parent?.name == "bubble" ?? false })?.parent as? BubbleNode)

        if let bubble = hit {
            bubble.pop { [weak self] in
                self?.soundManager?.play(.pop, volume: 1.0)
            }
            // spawn particle burst
            spawnPopParticles(at: bubble.position)
        }
    }

    // MARK: - Particles

    private func spawnPopParticles(at position: CGPoint) {
        guard let emitter = SKEmitterNode(fileNamed: "BubblePop") else {
            // fallback: create programmatic emitter
            let p = SKEmitterNode()
            p.position = position
            p.particleBirthRate = 80
            p.numParticlesToEmit = 40
            p.particleLifetime = 0.5
            p.particleLifetimeRange = 0.2
            p.particleSpeed = 80
            p.particleSpeedRange = 40
            p.emissionAngleRange = .pi * 2
            p.particleScale = 0.15
            p.particleScaleRange = 0.1
            p.particleScaleSpeed = -0.3
            p.particleAlpha = 0.8
            p.particleAlphaSpeed = -1.6
            p.particleColor = .white
            p.particleColorBlendFactor = 0.5
            p.particleBlendMode = .alpha
            addChild(p)
            p.run(SKAction.sequence([
                SKAction.wait(forDuration: 0.1),
                SKAction.run { p.particleBirthRate = 0 },
                SKAction.wait(forDuration: 0.7),
                SKAction.removeFromParent()
            ]))
            return
        }
        emitter.position = position
        addChild(emitter)
        emitter.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.8),
            SKAction.removeFromParent()
        ]))
    }
}
```

- [ ] **Step 2: 确认编译通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift build 2>&1 | tail -5
```
Expected: 编译成功

- [ ] **Step 3: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/BubbleScene.swift
git commit -m "feat: BubbleScene - 泡泡物理世界+增长+喷射+戳破+粒子"
```

---

## Task 7: ContentView 集成

**Files:**
- Modify: `Sources/BubbleMachine/ContentView.swift` (替换 stub)

**Interfaces:**
- Consumes: `BubbleController`, `BubbleScene`, `SoundManager`
- Produces: 完整的可交互 UI

- [ ] **Step 1: 重写 ContentView.swift**

```swift
import SwiftUI
import SpriteKit

struct ContentView: View {
    @EnvironmentObject var controller: BubbleController
    @StateObject private var soundManager = SoundManager()

    var body: some View {
        ZStack {
            // SpriteKit scene - 全屏背景
            SpriteView(scene: scene, options: [.allowsTransparency])
                .ignoresSafeArea()

            // 风格切换按钮 - 右上角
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

            // 泡泡机控制栏 - 底部
            VStack {
                Spacer()
                HStack(spacing: 60) {
                    // 按钮 A: 大泡泡 (长按)
                    bigBubbleButton

                    // 按钮 B: 小泡泡 (按住连发)
                    smallBubbleButton
                }
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            soundManager.preloadAll()
            // 注入 scene 和 soundManager 的弱引用
            scene.controller = controller
            scene.soundManager = soundManager
        }
    }

    // MARK: - Scene

    private var scene: BubbleScene {
        let scene = BubbleScene()
        scene.scaleMode = .resizeFill
        return scene
    }

    // MARK: - Big Bubble Button

    private var bigBubbleButton: some View {
        let longPress = LongPressGesture(minimumDuration: 0.05)
            .onChanged { _ in
                if !controller.isBlowingBig {
                    controller.startBigBubble()
                    // 在 scene 中生成泡泡节点
                    scene.spawnBigBubble(
                        at: CGPoint(x: UIScreen.main.bounds.width / 2 - 80, y: 200),
                        params: controller.currentStyle == .realistic
                            ? BubbleStyle.realisticParams(maxDiameter: 10)
                            : BubbleStyle.cartoonParams(maxDiameter: 10),
                        style: controller.currentStyle
                    )
                    soundManager.play(.blow, volume: 0.3)
                }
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

    // MARK: - Small Bubble Button

    private var smallBubbleButton: some View {
        let longPress = LongPressGesture(minimumDuration: 0.05)
            .onChanged { _ in
                if !controller.isBlowingSmall {
                    controller.startSmallBubbles()
                }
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
```

- [ ] **Step 2: 确认编译通过**

```bash
cd /Users/huaruoxu/DaoProject/game && swift build 2>&1 | tail -5
```
Expected: 编译成功

- [ ] **Step 3: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add Sources/BubbleMachine/ContentView.swift
git commit -m "feat: ContentView - SwiftUI 布局+长按手势连接场景"
```

---

## Task 8: 粒子文件与集成验证

**Files:**
- Create: `Sources/BubbleMachine/BubblePop.sks` (SpriteKit 粒子文件)
- Modify: `Sources/BubbleMachine/BubbleScene.swift` (fallback 改为引用 .sks)

**Note:** Xcode 中用 SpriteKit Particle Editor 创建 .sks 文件更方便，这里通过程序化方式创建一个基础的粒子文件。

- [ ] **Step 1: 以程序化方式生成 BubblePop.sks**

```bash
cat > /Users/huaruoxu/DaoProject/game/Sources/BubbleMachine/BubblePop.sks << 'SKS_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<document type="com.apple.SpriteKit.particle" version="1.0">
</document>
SKS_EOF
```

实际上 .sks 文件最好在 Xcode 中创建。作为替代，确保 BubbleScene 中 fallback 的程序化粒子已足够好看。本步骤因此跳过 .sks 创建，改为验证程序化粒子效果。

- [ ] **Step 2: 运行完整测试套件**

```bash
cd /Users/huaruoxu/DaoProject/game && swift test 2>&1
```
Expected: PASS — 11 个测试通过

- [ ] **Step 3: 提交**

```bash
cd /Users/huaruoxu/DaoProject/game
git add -A
git commit -m "feat: 粒子效果 - 程序化爆炸粒子 fallback"
```

---

## Task 9: 验证与收尾

**Files:** 无新增，验证整个应用在模拟器上可运行。

- [ ] **Step 1: 启动 iPad 模拟器并构建**

```bash
# 查找可用的 iPad 模拟器 UDID
xcrun simctl list devices available | grep -i "ipad" | head -3

# 构建 iOS app
cd /Users/huaruoxu/DaoProject/game
xcodebuild -scheme BubbleMachine -destination 'platform=iOS Simulator,name=iPad (10th generation)' build 2>&1 | tail -10
```

如果 SwiftPM 不支持直接 xcodebuild，需要先在 Xcode 中打开 Package.swift 生成 scheme。

- [ ] **Step 2: 手动验证清单**
  1. 启动后背景渐变出现（浅蓝→浅粉）
  2. 按住蓝色按钮 → 泡泡从底部出现并持续变大，伴随"呼"声
  3. 松手 → 泡泡飞走，带随机水平偏移
  4. 按住粉色按钮 → 连续小泡泡喷射
  5. 点击泡泡 → 爆开 + 粒子 + 破裂音效
  6. 点右上角按钮 → 风格在写实/卡通间切换
  7. 泡泡飘出屏幕顶部 → 自动消失

- [ ] **Step 3: 提交最终版本**

```bash
cd /Users/huaruoxu/DaoProject/game
git add -A
git commit -m "chore: 验证完成 - 构建通过 + 手动验收清单"
```

---

## Test Summary

| Task | 测试文件 | 测试数 |
|------|---------|--------|
| T2: BubbleStyle | `BubbleStyleTests.swift` | 4 |
| T4: BubbleController | `BubbleControllerTests.swift` | 7 |
| **Total** | | **11** |

T1, T3, T5-T9: 编译验证 + 手动验收（SpriteKit 场景渲染不适合单元测试）
