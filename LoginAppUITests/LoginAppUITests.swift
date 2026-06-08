
import XCTest


final class LoginAppUITests: XCTestCase {
    
    private var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-USE_MOCKS", "YES"]
        app.launchEnvironment["USE_MOCKS"] = "1"
        app.launchEnvironment["MOCK_NETWORK_ONLINE"] = "1"
        app.launchEnvironment["MOCK_AUTH_VALID_USERNAME"] = "test.user@example.com"
        app.launchEnvironment["MOCK_AUTH_VALID_PASSWORD"] = "password"
    }
    
    override func tearDownWithError() throws {
        app = nil
    }
    
    private func loginPage() -> LoginPage {
        return LoginPage(app: app)
    }
    
    @MainActor
    func testLoginButtonEnabledStates() throws {
        app.launch()
        let page = loginPage().waitUntilLoaded()
        
        XCTAssertFalse(page.isLoginEnabled, "Login button should be disabled initially")
        
        page.enterUsername("test.user@example.com")
        XCTAssertFalse(page.isLoginEnabled, "Login button should still be disabled until password is entered")
        
        page.enterPassword("abc")
        XCTAssertTrue(page.isLoginEnabled, "Login button should be enabled when both fields are non-empty")
        
        page.enterUsername("")
        XCTAssertFalse(page.isLoginEnabled, "Login should disable if username is cleared")
    }
    
    
    @MainActor
    func testInvalidPasswordShowsError() throws {
        app.launch()
        let page = loginPage().waitUntilLoaded()
        page.enterUsername("test.user@example.com")
            .enterPassword("WrongPassword!")
            .tapLogin()
        page.assertInvalidCredentialsMessage()
    }
    
    // MARK: - Test: Three failed attempts triggers lockout
    @MainActor
    func testThreeFailedAttemptsTriggersLockout() throws {
        app.launch()
        let page = loginPage().waitUntilLoaded()
        for _ in 0..<3 {
            page.enterUsername("test.user@example.com")
                .enterPassword("WrongPassword!")
                .tapLogin()
        }
        page.assertLockout()
    }
    
    
    @MainActor
    func testRememberMePersistsUsernameAcrossRelaunch() throws {
        
        app.launch()
        var page = loginPage().waitUntilLoaded()
        page.enterUsername("remember.me@example.com")
            .toggleRememberMe(on: true)
            .tapLogin()
        
        app.terminate()
        app.launch()
        
        page = loginPage().waitUntilLoaded()
        page.assertUsernameEquals("remember.me@example.com")
    }
    
    // MARK: - Test: Network offline blocks login
    @MainActor
    func testNetworkOfflineDisablesLoginAndShowsMessage() throws {
        app.launchEnvironment["MOCK_NETWORK_ONLINE"] = "0"
        app.launch()
        let page = loginPage().waitUntilLoaded()
        page.enterUsername("test.user@example.com")
            .enterPassword("abc123")
            .tapLogin()
        // Either disabled or shows offline error
        if page.isLoginEnabled {
            page.assertInvalidCredentialsMessage(timeout: 3)
        } else {
            XCTAssertFalse(page.isLoginEnabled, "Login should be disabled when offline")
        }
    }
    
    @MainActor
    func testUSerSuccessfulLoginNavigaesToContentView() throws {
        app.launch()
        let page = loginPage().waitUntilLoaded()
        page.enterUsername("test.user@example.com")
            .enterPassword("password")
            .tapLogin()
        let welcomeMessage = app.staticTexts["welcomeMessage"]
        XCTAssertTrue(welcomeMessage.waitForExistence(timeout: 5))
        
    }
    
}
