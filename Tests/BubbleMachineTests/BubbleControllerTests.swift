import XCTest
@testable import BubbleMachine

final class BubbleControllerTests: XCTestCase {
    func testInitialState() {
        let controller = BubbleController()
        XCTAssertFalse(controller.isBlowingBig)
        XCTAssertFalse(controller.isBlowingSmall)
    }
}
