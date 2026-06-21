# 吹泡泡机 (Bubble Machine)

iPad 儿童应用：SwiftUI + SpriteKit 泡泡机交互，长按吹大泡泡、按住连发小泡泡，支持写实/卡通双风格切换，AVAudioEngine 程序化音效。

## 技术栈

- **语言:** Swift 6.0
- **UI:** SwiftUI (壳) + SpriteKit (核)
- **音频:** AVAudioEngine (程序化生成，无外部音频文件)
- **平台:** iOS 17.0+, macOS 14.0+
- **构建:** SwiftPM (Package.swift) + 独立 Xcode 项目 (BubbleMachine.xcodeproj)

## 目录结构

```
Sources/BubbleMachine/     # 应用源码
  BubbleMachineApp.swift   # @main 入口
  BubbleController.swift   # ObservableObject 状态机
  BubbleScene.swift        # SKScene：泡泡生成/更新/点击/粒子
  BubbleNode.swift         # SKNode 子类：CGContext 程序化渲染泡泡纹理
  BubbleStyle.swift        # VisualStyle 枚举 + RandomBubbleParams + 参数工厂
  ContentView.swift        # SwiftUI 视图：场景 + 按钮
  SoundManager.swift       # @MainActor AVAudioEngine 程序化音效
  Info.plist               # iOS Bundle 配置 (com.bubblemachine.app)
Tests/BubbleMachineTests/  # 单元测试
  BubbleControllerTests.swift
  BubbleStyleTests.swift
```

## 关键约定

- **状态传递:** BubbleController 为 `@StateObject`，通过 `.environmentObject()` 注入视图和场景
- **泡泡纹理:** BubbleNode 用 `CGContext` 程序化渲染（不依赖外部图片），写实风格用径向渐变+彩虹叠加，卡通风格用纯色填充+高光点
- **颜色:** 直接用 `CGColor.init` 构造（不用 `UIColor`/`NSColor`），保证跨平台；HSB→RGB 手动转换（`cgHSB`）
- **平台适配:** `PlatformImage` typealias 桥接 UIImage/NSImage；`#if canImport(UIKit)` 分支触摸/鼠标
- **小泡泡生成:** 走场景的 `update(_:)` 循环 + `smallSpawnTimer` 累加，不单独开 Timer
- **粒子回退:** 先尝试加载 `BubblePop.sks`，失败时用 `SKEmitterNode` 程序化参数（保证无 .sks 文件也能跑）
- **@Published didSet:** 用 `if x > 1 { x = 1 } else if x < 0 { x = 0 }` 条件赋值，**不要**用 `min/max`——Swift 6 中会触发无限递归 SIGSEGV

## 常用命令

```bash
# 构建
swift build

# 测试
swift test

# 用 Xcode 打开（iOS 运行必须走 xcodeproj，Package.swift 的 .executable 在 iOS 上不生成 .app）
open BubbleMachine.xcodeproj
```

## 注意事项与坑

1. **iOS 运行必须用 `.xcodeproj`** — SwiftPM 的 `.executable` target 在 iOS 上不生成 `.app` bundle，需 `BubbleMachine.xcodeproj` 配置了 `PRODUCT_BUNDLE_IDENTIFIER` 和 `INFOPLIST_FILE` 才能在模拟器/真机运行
2. **AVAudioEngine channelCount 匹配** — `engine.connect(player, to: mainMixerNode, format: buffer.format)` 必须显式传入与 buffer 一致的 format，否则 engine 自动协商为立体声，单声道 buffer 会 crash
3. **@Published didSet 陷阱** — `min()`/`max()` 在 didSet 内永远赋值，导致无限递归；必须用条件 `if` 只在越界时赋值
4. **CGContext 坐标系** — 渲染前做了 `translateBy + scaleBy(x:1, y:-1)` 翻转 Y 轴，使绘制代码使用 UIKit 惯用的左上角原点
5. **`BubbleScene.update(_:)` deltaTime 有上限** — 用 `min(currentTime - last, 1.0/15.0)` 防止断点调试时单帧跨越过长时间导致跳跃
