import SpriteKit

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class BubbleScene: SKScene {
    weak var controller: BubbleController?
    var soundManager: SoundManager?

    private var bigBubble: BubbleNode?
    private var smallSpawnTimer: TimeInterval = 0
    private let smallSpawnInterval: TimeInterval = 1.0 / 4.0
    private var crazySpawnTimer: TimeInterval = 0
    private let crazySpawnInterval: TimeInterval = 1.0 / 30.0  // ~30 bursts/sec
    private var lastUpdateTime: TimeInterval?

    // MARK: - Setup

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        physicsWorld.gravity = .zero
        setupBackground()
    }

    private func setupBackground() {
        let image = renderGradient(size: size)
        let texture = SKTexture(image: image)
        let gradient = SKSpriteNode(texture: texture)
        gradient.position = CGPoint(x: size.width / 2, y: size.height / 2)
        gradient.zPosition = -10
        addChild(gradient)
    }

    private func renderGradient(size: CGSize) -> PlatformImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            // 1x1 transparent fallback
            let fb = CGContext(
                data: nil, width: 1, height: 1,
                bitsPerComponent: 8, bytesPerRow: 0,
                space: colorSpace, bitmapInfo: bitmapInfo
            )!
            let img = fb.makeImage()!
            #if canImport(UIKit)
            return UIImage(cgImage: img)
            #else
            return NSImage(cgImage: img, size: NSSize(width: 1, height: 1))
            #endif
        }

        let colors = [
            CGColor(red: 0.7, green: 0.85, blue: 1.0, alpha: 1.0),
            CGColor(red: 1.0, green: 0.75, blue: 0.85, alpha: 1.0),
        ] as CFArray
        let locations: [CGFloat] = [0, 1]
        if let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: colors,
            locations: locations
        ) {
            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }

        let cgImage = ctx.makeImage()!
        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #else
        return NSImage(cgImage: cgImage, size: size)
        #endif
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
        let clampedProgress = max(progress, 0.15)  // ensure minimum visible size
        bubble.updateGrowth(progress: clampedProgress, maxDiameter: ctrl.maxBigDiameter)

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

    func spawnCrazyBubble(at position: CGPoint, style: VisualStyle) {
        // Large variety: diameters 20–150, shooting left with chaos
        let diameter = CGFloat.random(in: 20...150)
        let alpha: CGFloat = style == .realistic
            ? CGFloat.random(in: 0.5...0.95)
            : 1.0
        let params = RandomBubbleParams(
            diameter: diameter,
            alpha: alpha,
            hueShift: CGFloat.random(in: -0.15...0.15),
            highlightStrength: CGFloat.random(in: 0.5...1.0),
            vx: CGFloat.random(in: -200...(-40)),
            vy: CGFloat.random(in: -60...120),
            colorName: style == .cartoon
                ? BubbleStyle.cartoonColors.randomElement()!.name
                : ""
        )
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
    }

    // MARK: - Update loop

    override func update(_ currentTime: TimeInterval) {
        guard let ctrl = controller else { return }

        let deltaTime: TimeInterval
        if let last = lastUpdateTime {
            deltaTime = min(currentTime - last, 1.0 / 15.0) // cap to avoid huge jumps
        } else {
            deltaTime = 1.0 / 60.0
        }
        lastUpdateTime = currentTime

        ctrl.tick(deltaTime: deltaTime)

        // Big bubble growth
        if ctrl.isBlowingBig, let bubble = bigBubble {
            bubble.updateGrowth(progress: ctrl.bigBubbleProgress, maxDiameter: ctrl.maxBigDiameter)
        }

        // Crazy mode: massive spawns from right edge
        if ctrl.isCrazyMode {
            crazySpawnTimer += deltaTime
            let burstsPerFrame = Int(crazySpawnTimer / crazySpawnInterval)
            if burstsPerFrame > 0 {
                crazySpawnTimer = crazySpawnTimer.truncatingRemainder(dividingBy: crazySpawnInterval)
                for _ in 0..<min(burstsPerFrame, 5) {
                    let y = CGFloat.random(in: 60...size.height - 60)
                    let pos = CGPoint(x: size.width - 10, y: y)
                    // Randomize style for variety
                    let style: VisualStyle = Bool.random() ? .realistic : .cartoon
                    spawnCrazyBubble(at: pos, style: style)
                }
            }
        } else {
            crazySpawnTimer = 0
        }

        // Small bubble spawning
        if ctrl.isBlowingSmall {
            smallSpawnTimer += deltaTime
            while smallSpawnTimer >= smallSpawnInterval {
                smallSpawnTimer -= smallSpawnInterval
                let pos = CGPoint(x: CGFloat.random(in: 60...size.width - 60), y: 120)
                spawnSmallBubble(at: pos, style: ctrl.currentStyle)
            }
        } else {
            smallSpawnTimer = 0
        }

        // Cleanup off-screen bubbles — all four edges
        let margin: CGFloat = 100
        for node in children where node.name == "bubble" {
            let p = node.position
            if p.x < -margin || p.x > size.width + margin
                || p.y < -margin || p.y > size.height + margin {
                node.removeFromParent()
            }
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

    // MARK: - Touch / Mouse

    #if canImport(UIKit)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        handleTap(at: touch.location(in: self))
    }
    #elseif canImport(AppKit)
    override func mouseDown(with event: NSEvent) {
        handleTap(at: event.location(in: self))
    }
    #endif

    // MARK: - Clear all bubbles

    func clearAllBubbles() {
        bigBubble?.removeFromParent()
        bigBubble = nil
        for node in children where node.name == "bubble" {
            node.removeFromParent()
        }
    }

    // MARK: - Tap handling

    func handleTap(at location: CGPoint) {
        let hitNodes = nodes(at: location)
        let hit = hitNodes.first { $0.name == "bubble" } as? BubbleNode
            ?? hitNodes.compactMap { $0.parent }.first { $0.name == "bubble" } as? BubbleNode

        if let bubble = hit {
            bubble.pop { [weak self] in
                self?.soundManager?.play(.pop, volume: 1.0)
            }
            spawnPopParticles(at: bubble.position)
        }
    }

    // MARK: - Particles

    private func spawnPopParticles(at position: CGPoint) {
        if let emitter = SKEmitterNode(fileNamed: "BubblePop") {
            emitter.position = position
            addChild(emitter)
            emitter.run(SKAction.sequence([
                SKAction.wait(forDuration: 0.8),
                SKAction.removeFromParent()
            ]))
            return
        }

        // Fallback: programmatic emitter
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
    }
}
