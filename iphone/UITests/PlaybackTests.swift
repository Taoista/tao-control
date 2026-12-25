import XCTest

final class DashboardTests: XCTestCase {
    func testInitialBoardAndSwipeNavigation() {
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launch()
        func slide(right: Bool) {
            let window = app.windows.firstMatch
            let left = window.coordinate(withNormalizedOffset: CGVector(dx:0.20,dy:0.45))
            let rightPoint = window.coordinate(withNormalizedOffset: CGVector(dx:0.70,dy:0.45))
            (right ? left : rightPoint).press(forDuration:0.05,thenDragTo:right ? rightPoint : left)
        }
        XCTAssertGreaterThan(app.windows.firstMatch.frame.width, app.windows.firstMatch.frame.height)
        for i in 0..<18 {
            let key = app.buttons["deckKey-"+String(i)]
            XCTAssertTrue(key.exists)
            XCTAssertGreaterThanOrEqual(key.frame.width,44)
        }
        XCTAssertFalse(app.buttons["Pausar"].exists)
        XCTAssertFalse(app.buttons["Avanzar diez segundos"].exists)
        slide(right:true)
        XCTAssertTrue(app.buttons["Mes siguiente"].waitForExistence(timeout:5))
        app.buttons["Mes siguiente"].tap()
        app.buttons["Hoy"].tap()
        slide(right:false)
        slide(right:false)
        XCTAssertFalse(app.buttons["clockDesign"].exists)
        XCTAssertFalse(app.buttons["clockColor"].exists)
        XCTAssertFalse(app.buttons["deckKey-0"].exists)
        slide(right:true)
        XCTAssertTrue(app.buttons["deckKey-17"].waitForExistence(timeout:5))
    }
}
