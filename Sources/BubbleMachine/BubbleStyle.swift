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

    static func seedParams(style: VisualStyle) -> RandomBubbleParams {
        switch style {
        case .realistic:
            return RandomBubbleParams(diameter: 30, alpha: 0.85, hueShift: 0,
                                       highlightStrength: 0.7, vx: 0, vy: 0, colorName: "")
        case .cartoon:
            let color = cartoonColors.randomElement()!
            return RandomBubbleParams(diameter: 30, alpha: 1.0, hueShift: 0,
                                       highlightStrength: 0.8, vx: 0, vy: 0, colorName: color.name)
        }
    }

    static func realisticParams(maxDiameter: CGFloat) -> RandomBubbleParams {
        let minD: CGFloat = maxDiameter <= 80 ? 30 : 10
        let safeMax = max(maxDiameter, minD)
        return RandomBubbleParams(
            diameter: CGFloat.random(in: minD...safeMax),
            alpha: CGFloat.random(in: 0.6...0.95),
            hueShift: CGFloat.random(in: -0.1...0.1),
            highlightStrength: CGFloat.random(in: 0.5...1.0),
            vx: CGFloat.random(in: -30...30),
            vy: CGFloat.random(in: 30...80),
            colorName: ""
        )
    }

    static func cartoonParams(maxDiameter: CGFloat) -> RandomBubbleParams {
        let minD: CGFloat = maxDiameter <= 80 ? 30 : 10
        let safeMax = max(maxDiameter, minD)
        let color = cartoonColors.randomElement()!
        return RandomBubbleParams(
            diameter: CGFloat.random(in: minD...safeMax),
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
