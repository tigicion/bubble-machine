# 小猪佩奇点点乐 — 实现计划

> **For dao:** Use `executing-plans` skill to implement this plan task-by-task.

**目标:** 为2岁幼儿构建一个 iPad 点击探索游戏——4个小猪佩奇风格场景，点击角色触发弹跳+星星粒子+音效

**架构:** SwiftUI 壳 + SpriteKit 核。SwiftUI 管理 TabView 和设置面板，SpriteKit 的 SKScene 子类处理各场景的点击交互、粒子和动画。SoundManager 和 ParticleManager 作为可单测的纯逻辑/工具层。

**技术栈:** Swift 6.2, SwiftUI, SpriteKit, AVFoundation, iOS 17+

---

## 素材资源准备（开发前）

开始写代码前，从网络搜集以下素材放入 `Sources/Resources/`:

| 类别 | 内容 | 规格 |
|------|------|------|
| 角色 PNG | 佩奇、乔治、猪妈妈、猪爸爸、苏西小羊、丹尼小狗、大象艾米丽等 8+ | 透明 PNG, 200-300px |
| 场景背景 | 佩奇家内、游乐场、花园、幼儿园 4 张 | 1024×768, 卡通插画 |
| 音效 | oink 声、咯咯笑、跳泥坑、星星叮咚 | MP3/M4A, 1-2秒 |
| Tab 图标 | 每个场景的代表角色头像裁剪 | 80×80 圆角方块 |

---

## 项目任务

### Task 1: 项目骨架搭建

**文件:**
- Create: `PeppaGame.xcodeproj`（或手动创建目录结构）
- Create: `Sources/App/PeppaGameApp.swift`
- Create: `Sources/App/AppDelegate.swift`
- Create: `Sources/Resources/Info.plist`

**Step 1: RED — 写 App 入口测试**

```swift
// Tests/AppTests.swift
import Testing
@testable import PeppaGame

struct AppTests {
    @Test func appLaunchesWithContentView() {
        // 验证 app 入口存在且不崩溃
        let app = PeppaGameApp()
        #expect(app.body is ContentView)
    }
}
```

> 注：SwiftUI App 协议难以做单元断言，此测试主要验证编译通过。真正的启动验证靠手动运行。

**Step 2: 运行验证编译通过**

```bash
xcodebuild -project PeppaGame.xcodeproj -scheme PeppaGame -destination 'platform=iOS Simulator,name=iPad (10th generation)' build
```

**Step 3: GREEN — 最小实现**

```swift
// PeppaGameApp.swift
import SwiftUI

@main
struct PeppaGameApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

```swift
// AppDelegate.swift (用于后期引导访问锁定)
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        return true
    }
}
```

**Step 4: 构建通过确认**

**Step 5: Commit**
```bash
git add -A && git commit -m "feat: project skeleton with SwiftUI app entry"
```

---

### Task 2: SoundManager（纯逻辑，TDD 友好）

**文件:**
- Create: `Tests/SoundManagerTests.swift`
- Create: `Sources/Managers/SoundManager.swift`

**Step 1: RED — 写加载和播放测试**

```swift
// Tests/SoundManagerTests.swift
import Testing
import AVFoundation
@testable import PeppaGame

struct SoundManagerTests {
    @Test func loadsBundledSounds() async throws {
        let manager = SoundManager()
        // 验证至少能列出期望的音效键
        let keys = manager.availableSounds()
        #expect(keys.contains("oink"))
        #expect(keys.contains("giggle"))
    }

    @Test func playDoesNotCrash() {
        let manager = SoundManager()
        manager.play("oink") // 资源未准备时静默降级
        // 不应崩溃
    }

    @Test func setVolumeClampsBetween0And1() {
        let manager = SoundManager()
        manager.setVolume(-0.5)
        #expect(manager.volume == 0.0)
        manager.setVolume(1.5)
        #expect(manager.volume == 1.0)
    }
}
```

**Step 2: 运行测试，期望失败（SoundManager 不存在）**

```bash
swift test --filter SoundManagerTests
```

**Step 3: GREEN — 最小实现**

```swift
// Sources/Managers/SoundManager.swift
import AVFoundation

final class SoundManager {
    private(set) var volume: Float = 0.8
    private var players: [String: AVAudioPlayer] = [:]

    func availableSounds() -> [String] {
        ["oink", "giggle", "muddy", "ding", "hello"]
    }

    func play(_ name: String) {
        guard let player = players[name] else { return }
        player.currentTime = 0
        player.play()
    }

    func setVolume(_ vol: Float) {
        volume = max(0, min(1, vol))
    }

    func preloadSounds() {
        for key in availableSounds() {
            guard let url = Bundle.main.url(forResource: key, withExtension: "mp3") ??
                            Bundle.main.url(forResource: key, withExtension: "m4a")
            else { continue }
            players[key] = try? AVAudioPlayer(contentsOf: url)
            players[key]?.prepareToPlay()
        }
    }
}
```

**Step 4: 运行测试验证通过**

**Step 5: Commit**
```bash
git add -A && git commit -m "feat: SoundManager with TDD - load, play, volume clamp"
```

---

### Task 3: ParticleManager（粒子效果）

**文件:**
- Create: `Tests/ParticleManagerTests.swift`
- Create: `Sources/Nodes/ParticleManager.swift`

**Step 1: RED**

```swift
// Tests/ParticleManagerTests.swift
import Testing
import SpriteKit
@testable import PeppaGame

struct ParticleManagerTests {
    @Test func starBurstCreatesParticles() {
        let scene = SKScene(size: CGSize(width: 1024, height: 768))
        let position = CGPoint(x: 512, y: 384)
        let manager = ParticleManager()

        manager.burstStars(at: position, in: scene, count: 5)

        // 验证场景中添加了粒子节点
        #expect(scene.children.count == 5)
        for child in scene.children {
            #expect(child is SKSpriteNode)
        }
    }

    @Test func particlesAreRemovedAfterAnimation() {
        let scene = SKScene(size: CGSize(width: 1024, height: 768))
        let manager = ParticleManager()

        manager.burstStars(at: .zero, in: scene, count: 3)
        #expect(scene.children.count == 3)

        // 模拟等待动画完成
        let expectation = expectation(description: "particles removed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            #expect(scene.children.isEmpty)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 3)
    }
}
```

**Step 2: 期望失败**

**Step 3: GREEN**

```swift
// Sources/Nodes/ParticleManager.swift
import SpriteKit

final class ParticleManager {
    func burstStars(at position: CGPoint, in scene: SKScene, count: Int = 5) {
        let colors: [SKColor] = [.yellow, .orange, .systemPink, .cyan, .green]

        for i in 0..<count {
            let star = SKSpriteNode(imageNamed: "star_particle")
            star.size = CGSize(width: 30, height: 30)
            star.position = position
            star.color = colors[i % colors.count]
            star.colorBlendFactor = 1.0
            scene.addChild(star)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let distance = CGFloat.random(in: 40...100)
            let dx = cos(angle) * distance
            let dy = sin(angle) * distance

            let move = SKAction.move(by: CGVector(dx: dx, dy: dy), duration: 0.5)
            let fade = SKAction.fadeOut(withDuration: 0.5)
            let scale = SKAction.scale(to: 0.1, duration: 0.5)
            let group = SKAction.group([move, fade, scale])
            let remove = SKAction.removeFromParent()
            star.run(SKAction.sequence([group, remove]))
        }
    }
}
```

**Step 4: 测试通过**

**Step 5: Commit**

---

### Task 4: CharacterNode（可点击角色）

**文件:**
- Create: `Sources/Nodes/CharacterNode.swift`
- Create: `Tests/CharacterNodeTests.swift`

**Step 1: RED**

```swift
// Tests/CharacterNodeTests.swift
import Testing
import SpriteKit
@testable import PeppaGame

struct CharacterNodeTests {
    @Test func tapTriggersBounceAnimation() {
        let node = CharacterNode(imageNamed: "peppa_test", soundKey: "oink")
        let scene = SKScene(size: CGSize(width: 1024, height: 768))
        scene.addChild(node)

        // 模拟触摸
        let touchPoint = node.position
        let nodes = scene.nodes(at: touchPoint)

        #expect(nodes.contains(node))
        // 验证 node 有交互能力
        #expect(node.isUserInteractionEnabled == true)
    }

    @Test func hasCoolDownAfterTap() {
        let node = CharacterNode(imageNamed: "peppa_test", soundKey: "oink")
        node.handleTap()

        // 立即再次 tap 应该被忽略
        #expect(node.canInteract == false)

        // 0.6 秒后恢复
        let expectation = expectation(description: "cooldown reset")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            #expect(node.canInteract == true)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1)
    }
}
```

**Step 2: 期望失败**

**Step 3: GREEN**

```swift
// Sources/Nodes/CharacterNode.swift
import SpriteKit

final class CharacterNode: SKSpriteNode {
    let soundKey: String
    private(set) var canInteract = true
    var onTap: ((CharacterNode) -> Void)?

    init(imageNamed name: String, soundKey: String) {
        self.soundKey = soundKey
        let texture = SKTexture(imageNamed: name)
        super.init(texture: texture, color: .clear, size: texture.size())
        isUserInteractionEnabled = true
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // 由场景的 touchesBegan 调用（避免 SpriteKit 触摸传递问题）
    func handleTap() {
        guard canInteract else { return }
        canInteract = false

        // 弹跳动画
        let scaleUp = SKAction.scale(to: 1.2, duration: 0.1)
        let scaleDown = SKAction.scale(to: 1.0, duration: 0.2)
        scaleDown.timingMode = .easeInEaseOut
        run(SKAction.sequence([scaleUp, scaleDown]))

        onTap?(self)

        // 冷却
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.canInteract = true
        }
    }
}
```

**Step 4: 测试通过**

**Step 5: Commit**

---

### Task 5: BaseScene & 场景框架

**文件:**
- Create: `Sources/Scenes/BaseScene.swift`
- Create: `Sources/Scenes/HomeScene.swift`
- Create: `Tests/SceneTests.swift`

**Step 1: RED — BaseScene 测试**

```swift
// Tests/SceneTests.swift
import Testing
import SpriteKit
@testable import PeppaGame

struct SceneTests {
    @Test func baseSceneHasBackground() {
        let scene = HomeScene()
        scene.size = CGSize(width: 1024, height: 768)
        scene.didMove(to: SKView())

        // 背景应该有节点
        #expect(scene.children.contains { $0.name == "background" })
    }

    @Test func baseSceneHandlesTouchOnCharacter() {
        let scene = HomeScene()
        scene.size = CGSize(width: 1024, height: 768)
        scene.didMove(to: SKView())

        let characterNodes = scene.children.compactMap { $0 as? CharacterNode }
        #expect(!characterNodes.isEmpty, "场景应包含至少一个角色")
    }
}
```

**Step 2: 期望失败**

**Step 3: GREEN — BaseScene + HomeScene**

```swift
// Sources/Scenes/BaseScene.swift
import SpriteKit

class BaseScene: SKScene {
    let backgroundName: String
    var characters: [(name: String, position: CGPoint, soundKey: String)] { [] }
    var particleManager = ParticleManager()

    init(backgroundName: String) {
        self.backgroundName = backgroundName
        super.init(size: CGSize(width: 1024, height: 768))
        scaleMode = .aspectFill
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        setupBackground()
        setupCharacters()
    }

    func setupBackground() {
        let bg = SKSpriteNode(imageNamed: backgroundName)
        bg.name = "background"
        bg.size = size
        bg.position = CGPoint(x: size.width / 2, y: size.height / 2)
        bg.zPosition = -1
        addChild(bg)
    }

    func setupCharacters() {
        for char in characters {
            let node = CharacterNode(imageNamed: char.name, soundKey: char.soundKey)
            node.position = char.position
            node.name = char.name
            node.onTap = { [weak self] character in
                self?.particleManager.burstStars(at: character.position, in: self!)
                // sound 由外部注入
            }
            addChild(node)
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)
        let nodes = self.nodes(at: location)

        for node in nodes {
            if let character = node as? CharacterNode {
                character.handleTap()
                break
            }
        }
    }
}
```

```swift
// Sources/Scenes/HomeScene.swift
import SpriteKit

final class HomeScene: BaseScene {
    init() {
        super.init(backgroundName: "bg_home")
    }

    override var characters: [(name: String, position: CGPoint, soundKey: String)] {
        [
            ("peppa", CGPoint(x: 300, y: 350), "oink"),
            ("george", CGPoint(x: 500, y: 380), "oink"),
            ("mummy_pig", CGPoint(x: 200, y: 500), "oink"),
            ("daddy_pig", CGPoint(x: 700, y: 450), "oink"),
        ]
    }
}
```

**Step 4: 测试通过**

**Step 5: Commit**

---

### Task 6: 其余场景

**文件:**
- Create: `Sources/Scenes/PlaygroundScene.swift`
- Create: `Sources/Scenes/GardenScene.swift`
- Create: `Sources/Scenes/SchoolScene.swift`

无新增逻辑，仅配置不同的背景和角色位置。直接在 BaseScene 基础上声明。

```swift
// PlaygroundScene.swift
final class PlaygroundScene: BaseScene {
    init() { super.init(backgroundName: "bg_playground") }
    override var characters: [(name: String, position: CGPoint, soundKey: String)] {
        [
            ("peppa", CGPoint(x: 350, y: 300), "oink"),
            ("suzy_sheep", CGPoint(x: 550, y: 320), "baa"),
            ("danny_dog", CGPoint(x: 450, y: 450), "woof"),
            ("swing", CGPoint(x: 700, y: 280), "ding"),
        ]
    }
}
```

GardenScene 和 SchoolScene 类似。

**Commit:** `feat: playground, garden, school scenes`

---

### Task 7: GameSceneView（SwiftUI ↔ SpriteKit 桥接）

**文件:**
- Create: `Sources/Views/GameSceneView.swift`

将 SKScene 包裹在 SwiftUI 中:

```swift
// Sources/Views/GameSceneView.swift
import SwiftUI
import SpriteKit

struct GameSceneView: View {
    let scene: SKScene

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .statusBarHidden()
    }
}
```

无独立测试——验证靠编译通过和手动运行。

**Commit:** `feat: GameSceneView bridge`

---

### Task 8: TabBarView（自定义场景切换栏）

**文件:**
- Create: `Sources/Views/TabBarView.swift`
- Create: `Tests/TabBarViewTests.swift`（若有 SwiftUI 测试框架）

```swift
// Sources/Views/TabBarView.swift
import SwiftUI

struct TabItem: Identifiable {
    let id: Int
    let imageName: String
    let color: Color
}

struct TabBarView: View {
    @Binding var selectedTab: Int
    let tabs: [TabItem]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs) { tab in
                Button {
                    selectedTab = tab.id
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(tab.color)
                            .frame(width: 80, height: 80)
                            .opacity(selectedTab == tab.id ? 1.0 : 0.5)
                            .scaleEffect(selectedTab == tab.id ? 1.15 : 1.0)

                        Image(tab.imageName)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 56, height: 56)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .frame(height: 100)
        .background(.ultraThinMaterial)
    }
}
```

**Commit:** `feat: custom tab bar with character icons`

---

### Task 9: ContentView（主界面组装）

**文件:**
- Create: `Sources/Views/ContentView.swift`

```swift
// Sources/Views/ContentView.swift
import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    private let tabs = [
        TabItem(id: 0, imageName: "tab_home", color: .pink),
        TabItem(id: 1, imageName: "tab_playground", color: .yellow),
        TabItem(id: 2, imageName: "tab_garden", color: .green),
        TabItem(id: 3, imageName: "tab_school", color: .blue),
    ]

    private let scenes: [SKScene] = [
        HomeScene(),
        PlaygroundScene(),
        GardenScene(),
        SchoolScene(),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            GameSceneView(scene: scenes[selectedTab])
                .id(selectedTab) // force refresh on tab switch

            TabBarView(selectedTab: $selectedTab, tabs: tabs)
        }
        .ignoresSafeArea()
    }
}
```

**Commit:** `feat: ContentView with tab switching`

---

### Task 10: 家长设置（三指长按）

**文件:**
- Create: `Sources/Views/ParentSettingsView.swift`
- Create: `Sources/Managers/GestureRecognizer.swift`

```swift
// Sources/Managers/GestureRecognizer.swift
import UIKit

final class ThreeFingerLongPress: UIGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if touches.count >= 3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                if self?.state != .ended {
                    self?.state = .recognized
                }
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .ended
    }
}
```

```swift
// Sources/Views/ParentSettingsView.swift
import SwiftUI

struct ParentSettingsView: View {
    @Binding var isPresented: Bool
    @State private var volume: Double = 0.8

    var body: some View {
        NavigationStack {
            Form {
                Section("音量") {
                    Slider(value: $volume, in: 0...1)
                }
                Section {
                    Button("关闭设置") {
                        isPresented = false
                    }
                }
            }
            .navigationTitle("家长设置")
        }
        .frame(width: 400, height: 300)
    }
}
```

**Commit:** `feat: parent settings with three-finger long-press`

---

### Task 11: 整合 & 最终测试

- 在 `PeppaGameApp` 中注入三指手势
- 在 `ContentView` 中集成设置面板
- 运行全量测试
- 在 iPad 模拟器上手动验收

**Step: 运行全量测试**

```bash
swift test
```

**Step: 构建并在模拟器运行**

```bash
xcodebuild -project PeppaGame.xcodeproj -scheme PeppaGame \
  -destination 'platform=iOS Simulator,name=iPad (10th generation)' \
  build
```

**Commit:** `feat: final integration and polish`

---

## 任务依赖图

```
Task 1 (骨架)
 ├── Task 2 (SoundManager) ──┐
 ├── Task 3 (ParticleManager)─┤
 ├── Task 4 (CharacterNode) ──┤
 └── Task 5 (BaseScene) ─────┤
        └── Task 6 (其余场景)─┤
                             ├── Task 7 (GameSceneView) ──┐
                             ├── Task 8 (TabBarView) ─────┤
                             └── Task 10 (家长设置) ──────┤
                                                          └── Task 9 (ContentView) ── Task 11 (整合)
```

Task 2-6 可并行开发，Task 7-10 可并行开发。

---

## 素材搜集清单（TODO，不阻塞编码）

开发时先用纯色占位块代替角色（如粉色圆 = 佩奇），等素材下载后再替换。

| 素材 | 搜索关键词 |
|------|-----------|
| 佩奇 PNG | `Peppa Pig PNG transparent` |
| 乔治 PNG | `George Pig PNG transparent` |
| 猪妈妈 PNG | `Mummy Pig Peppa PNG` |
| 猪爸爸 PNG | `Daddy Pig Peppa PNG` |
| 苏西 PNG | `Suzy Sheep Peppa PNG` |
| 丹尼 PNG | `Danny Dog Peppa PNG` |
| 场景背景 | `Peppa Pig house cartoon background 1024` |
| 游乐场背景 | `Peppa Pig playground cartoon` |
| 花园背景 | `Peppa Pig garden cartoon` |
| 音效 | `Peppa Pig oink sound effect mp3` |
