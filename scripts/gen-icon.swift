#!/usr/bin/env swift

import Foundation
import CoreGraphics
import ImageIO

let size = 1024
let r = CGFloat(size)

guard let ctx = CGContext(
    data: nil,
    width: size, height: size,
    bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    print("Failed to create CGContext")
    exit(1)
}

// 翻转 Y 轴，使绘制按 UIKit 坐标系（左上角原点）
ctx.translateBy(x: 0, y: r)
ctx.scaleBy(x: 1, y: -1)

let rect = CGRect(x: 0, y: 0, width: r, height: r)

// 1. 圆角背景（iOS 图标风格，圆角 ≈ r * 0.225）
let cornerRadius = r * 0.225
let bgPath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
ctx.addPath(bgPath)
ctx.clip()

// 2. 深蓝→紫渐变背景
let bgColors = [
    CGColor(red: 0.05, green: 0.15, blue: 0.45, alpha: 1.0),
    CGColor(red: 0.30, green: 0.10, blue: 0.55, alpha: 1.0),
] as CFArray
let bgLocations: [CGFloat] = [0, 1]
if let bgGrad = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(),
    colors: bgColors,
    locations: bgLocations
) {
    ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: r), options: [])
}

// 3. 大泡泡（中心偏下）
let bubbleCenter = CGPoint(x: r * 0.5, y: r * 0.55)
let bubbleRadius = r * 0.30

// 泡泡主体渐变（白→浅蓝→蓝）
let bubbleColors = [
    CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95),
    CGColor(red: 0.5, green: 0.80, blue: 1.0, alpha: 0.85),
    CGColor(red: 0.2, green: 0.55, blue: 1.0, alpha: 0.90),
] as CFArray
let bubbleLocations: [CGFloat] = [0.0, 0.55, 1.0]

if let bubbleGrad = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(),
    colors: bubbleColors,
    locations: bubbleLocations
) {
    ctx.saveGState()
    ctx.addEllipse(in: CGRect(
        x: bubbleCenter.x - bubbleRadius,
        y: bubbleCenter.y - bubbleRadius,
        width: bubbleRadius * 2,
        height: bubbleRadius * 2
    ))
    ctx.clip()
    let start = CGPoint(x: bubbleCenter.x - bubbleRadius * 0.6, y: bubbleCenter.y - bubbleRadius * 0.6)
    let end   = CGPoint(x: bubbleCenter.x + bubbleRadius * 0.8, y: bubbleCenter.y + bubbleRadius * 0.8)
    ctx.drawLinearGradient(bubbleGrad, start: start, end: end, options: [])
    ctx.restoreGState()
}

// 彩虹叠加
let hueBase: CGFloat = 0.55
for i in 0..<8 {
    let t = CGFloat(i) / 7.0
    let h = hueBase + t * 0.12
    let color = cgHSB(h: h, s: 0.4, b: 1.0, alpha: 0.12)
    ctx.setFillColor(color)
    let bandY = bubbleCenter.y - bubbleRadius + t * bubbleRadius * 2
    let bandH = bubbleRadius * 0.3
    ctx.fillEllipse(in: CGRect(
        x: bubbleCenter.x - bubbleRadius,
        y: bandY - bandH / 2,
        width: bubbleRadius * 2,
        height: bandH
    ))
}

// 泡泡高光
let hlRect = CGRect(
    x: bubbleCenter.x - bubbleRadius * 0.48,
    y: bubbleCenter.y - bubbleRadius * 0.72,
    width: bubbleRadius * 0.55,
    height: bubbleRadius * 0.40
)
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.55))
ctx.fillEllipse(in: hlRect)

// 泡泡边缘光
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.6))
ctx.setLineWidth(3)
ctx.strokeEllipse(in: CGRect(
    x: bubbleCenter.x - bubbleRadius + 1,
    y: bubbleCenter.y - bubbleRadius + 1,
    width: bubbleRadius * 2 - 2,
    height: bubbleRadius * 2 - 2
))

// 4. 小泡泡（装饰）
let smallBubbles: [(CGPoint, CGFloat)] = [
    (CGPoint(x: r * 0.22, y: r * 0.25), r * 0.06),
    (CGPoint(x: r * 0.78, y: r * 0.22), r * 0.08),
    (CGPoint(x: r * 0.30, y: r * 0.75), r * 0.05),
    (CGPoint(x: r * 0.72, y: r * 0.78), r * 0.07),
    (CGPoint(x: r * 0.15, y: r * 0.45), r * 0.04),
    (CGPoint(x: r * 0.85, y: r * 0.50), r * 0.05),
]

for (center, radius) in smallBubbles {
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.35))
    ctx.fillEllipse(in: CGRect(
        x: center.x - radius, y: center.y - radius,
        width: radius * 2, height: radius * 2
    ))
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.30))
    ctx.setLineWidth(1)
    ctx.strokeEllipse(in: CGRect(
        x: center.x - radius, y: center.y - radius,
        width: radius * 2, height: radius * 2
    ))
}

// 保存 PNG
guard let image = ctx.makeImage() else {
    print("Failed to create CGImage")
    exit(1)
}

let outputPath = "Sources/BubbleMachine/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
let url = URL(fileURLWithPath: outputPath)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
    print("Failed to create image destination")
    exit(1)
}
CGImageDestinationAddImage(dest, image, nil)
guard CGImageDestinationFinalize(dest) else {
    print("Failed to write PNG")
    exit(1)
}

print("✅ Icon saved to \(outputPath)")


// MARK: - HSB helper

func cgHSB(h: CGFloat, s: CGFloat, b: CGFloat, alpha: CGFloat) -> CGColor {
    let hue = h.truncatingRemainder(dividingBy: 1.0)
    let c = b * s
    let x = c * (1 - abs((hue * 6).truncatingRemainder(dividingBy: 2) - 1))
    let m = b - c
    let (r, g, bl): (CGFloat, CGFloat, CGFloat)
    switch Int(hue * 6) {
    case 0: (r, g, bl) = (c, x, 0)
    case 1: (r, g, bl) = (x, c, 0)
    case 2: (r, g, bl) = (0, c, x)
    case 3: (r, g, bl) = (0, x, c)
    case 4: (r, g, bl) = (x, 0, c)
    case 5: (r, g, bl) = (c, 0, x)
    default: (r, g, bl) = (0, 0, 0)
    }
    return CGColor(red: r + m, green: g + m, blue: bl + m, alpha: alpha)
}
