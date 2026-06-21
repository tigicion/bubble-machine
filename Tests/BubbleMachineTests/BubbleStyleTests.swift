import XCTest
@testable import BubbleMachine

final class BubbleStyleTests: XCTestCase {
    func testRealisticParamsWithinBounds() {
        let params = BubbleStyle.realisticParams(maxDiameter: 80)
        XCTAssertGreaterThanOrEqual(params.diameter, 30)
        XCTAssertLessThanOrEqual(params.diameter, 80)
        XCTAssertGreaterThanOrEqual(params.alpha, 0.3)
        XCTAssertLessThanOrEqual(params.alpha, 0.95)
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

    func testTinyMaxDiameterDoesNotCrash() {
        // maxDiameter=10 was causing 30...10 crash
        let params = BubbleStyle.realisticParams(maxDiameter: 10)
        XCTAssertGreaterThanOrEqual(params.diameter, 10)
        XCTAssertLessThanOrEqual(params.diameter, 30)
    }

    func testSeedParams() {
        let r = BubbleStyle.seedParams(style: .realistic)
        XCTAssertEqual(r.diameter, 30)
        let c = BubbleStyle.seedParams(style: .cartoon)
        XCTAssertEqual(c.diameter, 30)
        XCTAssertEqual(c.alpha, 1.0)
    }
}
