import SpriteKit
import CoreGraphics

#if canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
typealias PlatformImage = NSImage
#endif

final class BubbleNode: SKNode {
    private let sprite: SKSpriteNode
    private let params: RandomBubbleParams
    private var currentStyle: VisualStyle

    var diameter: CGFloat { params.diameter }

    init(params: RandomBubbleParams, style: VisualStyle) {
        self.params = params
        self.currentStyle = style
        let texture = SKTexture(image: Self.renderBubble(params: params, style: style))
        self.sprite = SKSpriteNode(texture: texture)
        super.init()
        self.sprite.size = CGSize(width: params.diameter, height: params.diameter)
        addChild(sprite)
        self.name = "bubble"
    }

    required init?(coder aDecoder: NSCoder) { fatalError() }

    // MARK: - Texture rendering

    static func renderBubble(params: RandomBubbleParams, style: VisualStyle) -> PlatformImage {
        let size = CGSize(width: params.diameter, height: params.diameter)
        let cgImage = renderBubbleCGImage(params: params, style: style, size: size)
        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #else
        return NSImage(cgImage: cgImage, size: size)
        #endif
    }

    private static func renderBubbleCGImage(
        params: RandomBubbleParams, style: VisualStyle, size: CGSize
    ) -> CGImage {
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
            // Fallback: 1x1 transparent image
            let fallback = CGContext(
                data: nil, width: 1, height: 1,
                bitsPerComponent: 8, bytesPerRow: 0,
                space: colorSpace, bitmapInfo: bitmapInfo
            )!
            return fallback.makeImage()!
        }

        // Flip coordinate system: CGContext origin is bottom-left,
        // but our drawing code uses top-left (UIKit convention).
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: 1, y: -1)

        let rect = CGRect(origin: .zero, size: size)
        switch style {
        case .realistic:
            drawRealistic(in: ctx, rect: rect, params: params)
        case .cartoon:
            drawCartoon(in: ctx, rect: rect, params: params)
        }

        return ctx.makeImage()!
    }

    // MARK: - Realistic rendering

    private static func drawRealistic(
        in cg: CGContext, rect: CGRect, params: RandomBubbleParams
    ) {
        let cx = rect.midX, cy = rect.midY, r = rect.width / 2
        let baseAlpha = params.alpha

        // 1. Base radial gradient (white center -> light blue edge)
        let colors = [
            cgGray(1.0, alpha: baseAlpha * 0.3),
            cgRGB(0.6, 0.85, 1.0, alpha: baseAlpha * 0.5),
            cgRGB(0.4, 0.7, 1.0, alpha: baseAlpha * 0.6),
        ] as CFArray
        let locations: [CGFloat] = [0.0, 0.6, 1.0]
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: locations
        ) {
            cg.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: cx - r * 0.15, y: cy - r * 0.15),
                startRadius: r * 0.05,
                endCenter: CGPoint(x: cx, y: cy),
                endRadius: r,
                options: []
            )
        }

        // 2. Iridescent rainbow overlay
        let hue = 0.55 + params.hueShift
        let iridescentColors = stride(from: 0.0, through: 1.0, by: 0.1).map { t -> CGColor in
            cgHSB(h: hue + t * 0.15, s: 0.5, b: 1.0, alpha: baseAlpha * 0.15)
        }
        if let iriGrad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: iridescentColors as CFArray,
            locations: nil
        ) {
            cg.saveGState()
            // Clip to circular region (2px inset) so gradient stays inside bubble
            cg.addEllipse(in: rect.insetBy(dx: 2, dy: 2))
            cg.clip()
            cg.drawLinearGradient(
                iriGrad,
                start: CGPoint(x: rect.minX, y: cy),
                end: CGPoint(x: rect.maxX, y: cy),
                options: []
            )
            cg.restoreGState()
        }

        // 3. Rim light (thin white ring at edge)
        cg.setStrokeColor(cgGray(1.0, alpha: baseAlpha * params.highlightStrength * 0.4))
        cg.setLineWidth(2)
        cg.strokeEllipse(in: rect.insetBy(dx: 1, dy: 1))

        // 4. Specular highlight (white ellipse at top-left)
        let highlightRect = CGRect(
            x: cx - r * 0.35, y: cy - r * 0.65,
            width: r * 0.5, height: r * 0.35
        )
        cg.setFillColor(cgGray(1.0, alpha: baseAlpha * params.highlightStrength * 0.6))
        cg.fillEllipse(in: highlightRect)
    }

    // MARK: - Cartoon rendering

    private static func drawCartoon(
        in cg: CGContext, rect: CGRect, params: RandomBubbleParams
    ) {
        let r = rect.width / 2
        let cx = rect.midX, cy = rect.midY
        guard let (red, green, blue) = BubbleStyle.cartoonColor(named: params.colorName) else {
            return
        }

        // 1. Filled circle with slight transparency
        cg.setFillColor(cgRGB(red, green, blue, alpha: 0.85))
        cg.fillEllipse(in: rect)

        // 2. Edge stroke
        cg.setStrokeColor(cgGray(0.2, alpha: 0.5))
        cg.setLineWidth(2.5)
        cg.strokeEllipse(in: rect.insetBy(dx: 1.25, dy: 1.25))

        // 3. White highlight dot (top-left)
        let dotR = r * 0.2
        let dotRect = CGRect(
            x: cx - r * 0.4 - dotR,
            y: cy - r * 0.5 - dotR,
            width: dotR * 2,
            height: dotR * 2
        )
        cg.setFillColor(cgGray(1.0, alpha: 1.0))
        cg.fillEllipse(in: dotRect)
    }

    // MARK: - Color helpers (cross-platform CGColor)

    private static func cgRGB(
        _ r: CGFloat, _ g: CGFloat, _ b: CGFloat, alpha: CGFloat
    ) -> CGColor {
        CGColor(red: r, green: g, blue: b, alpha: alpha)
    }

    private static func cgGray(_ white: CGFloat, alpha: CGFloat) -> CGColor {
        CGColor(gray: white, alpha: alpha)
    }

    /// Convert HSB to CGColor (avoids UIColor/NSColor platform dependency).
    private static func cgHSB(
        h: CGFloat, s: CGFloat, b: CGFloat, alpha: CGFloat
    ) -> CGColor {
        let chroma = b * s
        let hueSegment = (h * 6).truncatingRemainder(dividingBy: 2) - 1
        let x = chroma * (1 - abs(hueSegment))
        let m = b - chroma

        var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0
        switch Int(h * 6) {
        case 0: r = chroma; g = x
        case 1: r = x;      g = chroma
        case 2: g = chroma; bl = x
        case 3: g = x;      bl = chroma
        case 4: r = x;      bl = chroma
        case 5: r = chroma; bl = x
        default: break
        }
        return CGColor(red: r + m, green: g + m, blue: bl + m, alpha: alpha)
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
                diameter: size,
                alpha: params.alpha,
                hueShift: params.hueShift,
                highlightStrength: params.highlightStrength,
                vx: params.vx,
                vy: params.vy,
                colorName: params.colorName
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
