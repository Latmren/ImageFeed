//
//  ImageFeedUITests.swift
//  ImageFeedUITests
//
//  Created by Dmitry Zherebyatnikov on 18.08.2026.
//

import XCTest

class ImageFeedUITests: XCTestCase {
    private let app = XCUIApplication()  // переменная приложения

    override func setUpWithError() throws {
        continueAfterFailure = false  // настройка выполнения тестов, которая прекратит выполнения тестов, если в тесте что-то пошло не так

        app.launch()  // запускаем приложение перед каждым тестом
    }

    func testAuth() throws {
        app.buttons["Authenticate"].tap()
        let webView = app.webViews["UnsplashWebView"]
        XCTAssertTrue(webView.waitForExistence(timeout: 5))

        let loginTextField = webView.descendants(matching: .textField).element
        XCTAssertTrue(loginTextField.waitForExistence(timeout: 5))
        loginTextField.tap()
        loginTextField.typeText("<YOUR_LOGIN_HERE>")
        webView.swipeUp()

        let passwordTextField = webView.descendants(matching: .secureTextField)
            .element
        XCTAssertTrue(passwordTextField.waitForExistence(timeout: 5))
        passwordTextField.tap()
        passwordTextField.typeText("<YOUR_PASSWORD_HERE>")
        webView.swipeUp()

        webView.buttons["Login"].tap()

        let tablesQuery = app.tables
        let cell = tablesQuery.children(matching: .cell).element(boundBy: 0)

        XCTAssertTrue(cell.waitForExistence(timeout: 15))
        // тестируем сценарий авторизации
    }

    func testFeed() throws {
        let table = app.tables.element
        let firstCell = table.cells.element(boundBy: 0)

        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))

        // Test feed scrolling
        table.swipeUp()
        table.swipeDown()

        // After scrolling, return to a predictable visible cell
        let cellToLike = table.cells.element(boundBy: 0)
        XCTAssertTrue(cellToLike.waitForExistence(timeout: 5))

        let likeButtonOff = cellToLike.buttons["like button off"]
        let likeButtonOn = cellToLike.buttons["like button on"]

        if likeButtonOff.exists {
            likeButtonOff.tap()

            let updatedLikeButtonOn =
                table.cells.element(boundBy: 0)
                    .buttons["like button on"]

            XCTAssertTrue(
                updatedLikeButtonOn.waitForExistence(timeout: 5)
            )

            updatedLikeButtonOn.tap()

        } else {
            XCTAssertTrue(likeButtonOn.exists)

            likeButtonOn.tap()

            let updatedLikeButtonOff =
                table.cells.element(boundBy: 0)
                    .buttons["like button off"]

            XCTAssertTrue(
                updatedLikeButtonOff.waitForExistence(timeout: 5)
            )

            updatedLikeButtonOff.tap()
        }

        let cellToOpen = table.cells.element(boundBy: 0)
        XCTAssertTrue(cellToOpen.waitForExistence(timeout: 5))

        cellToOpen.tap()

        let image = app.scrollViews.images.element(boundBy: 0)
        XCTAssertTrue(image.waitForExistence(timeout: 5))

        image.pinch(withScale: 3, velocity: 1)
        image.pinch(withScale: 0.5, velocity: -1)

        let backButton = app.buttons["back button"]
        XCTAssertTrue(backButton.waitForExistence(timeout: 2))

        backButton.tap()
    }

    func testProfile() throws {
        sleep(3)
        app.tabBars.buttons.element(boundBy: 1).tap()

        XCTAssertTrue(app.staticTexts["Дмитрий Жеребятников"].exists)
        XCTAssertTrue(app.staticTexts["@latmren"].exists)

        let logoutButton = app.buttons["logout button"]
        XCTAssertTrue(logoutButton.waitForExistence(timeout: 1))
        
        logoutButton.tap()

        app.alerts["Пока, пока!"].scrollViews.otherElements.buttons["Да"].tap()
    }
}
