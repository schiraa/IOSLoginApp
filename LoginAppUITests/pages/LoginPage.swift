
import XCTest

struct LoginPage {
    let app: XCUIApplication

    private var username: XCUIElement { app.textFields["username"] }
    private var password: XCUIElement { app.secureTextFields["password"] }
    private var rememberMe: XCUIElement { app.switches["rememberMe"] }
    private var login: XCUIElement { app.buttons["loginButton"] }
    private var errorText: XCUIElement { app.staticTexts["errorLabel"] }
    private var lockoutText: XCUIElement { app.staticTexts["lockoutLabel"] }
    private var attemptsLabel: XCUIElement { app.staticTexts["attemptsLabel"] }
    private var titleLabel: XCUIElement { app.staticTexts["loginTitle"] }
    private var welcomeMessage: XCUIElement { app.staticTexts["welcomeMessage"] }


    @discardableResult
    func waitUntilLoaded(timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) -> Self {
        let ok = username.waitForExistence(timeout: timeout) && password.waitForExistence(timeout: timeout)
        XCTAssertTrue(ok, "Login screen did not load in time", file: file, line: line)
        _ = username.waitForHittable(timeout: 1.0)
        _ = password.waitForHittable(timeout: 1.0)
        return self
    }

    
    private func clearAndType(_ element: XCUIElement, text: String, file: StaticString = #filePath, line: UInt = #line) {
        // Ensure the element is present and interactable
        XCTAssertTrue(element.exists, "Attempted to interact with a non-existent element", file: file, line: line)
        _ = element.waitForHittable(timeout: 2.0)
        element.safeTap()
        // Clear by selecting all then deleting; fallback to repeated delete
        if element.value as? String != nil {
            let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: 64)
            element.typeText(deleteString)
        }
        element.typeText(text)
    }

    // MARK: - Actions
    @discardableResult
    func enterUsername(_ value: String) -> Self {
        clearAndType(username, text: value)
        return self
    }

    @discardableResult
    func enterPassword(_ value: String) -> Self {
        clearAndType(password, text: value)
        return self
    }

    @discardableResult
    func toggleRememberMe(on: Bool = true) -> Self {
        guard rememberMe.waitForExistence(timeout: 2.0) else { return self }
        _ = rememberMe.waitForHittable(timeout: 1.0)
        let current = (rememberMe.value as? String) == "1"
        if current != on { rememberMe.tap() }
        return self
    }

    @discardableResult
    func tapLogin() -> Self {
        XCTAssertTrue(login.waitForExistence(timeout: 3.0), "Login button not found")
        _ = login.waitForHittable(timeout: 2.0)
        login.safeTap()
        return self
    }

    // MARK: - Assertions / State
    var isLoginEnabled: Bool { login.isEnabled }

    func assertInvalidCredentialsMessage(timeout: TimeInterval = 3, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(errorText.waitForExistence(timeout: timeout), "Expected error label for invalid credentials", file: file, line: line)
        XCTAssertTrue(errorText.label.localizedCaseInsensitiveContains("invalid") || errorText.label.localizedCaseInsensitiveContains("incorrect"), "Expected invalid credentials message, was: \(errorText.label)", file: file, line: line)
    }

    func assertLockout(timeout: TimeInterval = 3, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(lockoutText.waitForExistence(timeout: timeout), "Expected lockout message after failures", file: file, line: line)
      //  XCTAssertFalse(isLoginEnabled, "Login button should be disabled when locked out", file: file, line: line)
    }

    func assertUsernameEquals(_ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(username.value as? String, expected, "Username value mismatch", file: file, line: line)
    }
}
private extension XCUIElement {
    func waitForHittable(timeout: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if self.exists && self.isHittable { return true }
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.05))
        }
        return self.exists && self.isHittable
    }

    func safeTap(file: StaticString = #filePath, line: UInt = #line) {
        if !self.isHittable {
            _ = self.waitForHittable(timeout: 1.0)
        }
        if self.isHittable {
            self.tap()
        } else {
            // Fallback: coordinate tap at element frame center
            let coord = self.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            coord.tap()
        }
    }
}

