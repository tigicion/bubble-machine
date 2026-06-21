import XCTest
@testable import BubbleMachine

final class BubbleControllerTests: XCTestCase {
    func testInitialState() {
        let ctrl = BubbleController()
        XCTAssertFalse(ctrl.isBlowingBig)
        XCTAssertFalse(ctrl.isBlowingSmall)
        XCTAssertFalse(ctrl.isCrazyMode)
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

    func testCrazyModeToggle() {
        let ctrl = BubbleController()
        XCTAssertFalse(ctrl.isCrazyMode)
        ctrl.toggleCrazyMode()
        XCTAssertTrue(ctrl.isCrazyMode)
        ctrl.toggleCrazyMode()
        XCTAssertFalse(ctrl.isCrazyMode)
    }
}
