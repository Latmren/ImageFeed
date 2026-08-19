//
//  ProfileTests.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.08.2026.
//

import XCTest

@testable import ImageFeed

final class ProfileLogoutServiceSpy: ProfileLogoutServiceProtocol {
    var logoutCalled = false

    func logout(completion: @escaping () -> Void) {
        logoutCalled = true
        completion()
    }
}

final class ProfilePresenterSpy: ProfilePresenterProtocol {
    func logout() {
        
    }
    
    var view: ProfileViewControllerProtocol?

    var viewDidLoadCalled = false

    func viewDidLoad() {
        viewDidLoadCalled = true
    }
    
    func didUpdateAvatar() {
    }
}

final class ProfileViewControllerSpy: ProfileViewControllerProtocol {
    var presenter: ProfilePresenterProtocol?

    var updateProfileDetailsCalled = false

    var name: String?
    var loginName: String?
    var bio: String?
    
    var updateAvatarCalled = false
    var avatarURL: URL?
    
    var didLogoutCalled = false

    func didLogout() {
        didLogoutCalled = true
    }

    func updateAvatar(with url: URL) {
        updateAvatarCalled = true
        avatarURL = url
    }

    func updateProfileDetails(
        name: String,
        loginName: String,
        bio: String
    ) {
        updateProfileDetailsCalled = true

        self.name = name
        self.loginName = loginName
        self.bio = bio
    }
}

final class ProfileServiceStub: ProfileServiceProtocol {
    var profile: Profile?

    init(profile: Profile?) {
        self.profile = profile
    }
}

final class ProfileImageServiceStub: ProfileImageServiceProtocol {
    var avatarURL: String?

    init(avatarURL: String?) {
        self.avatarURL = avatarURL
    }
}


@MainActor
final class ProfileTests: XCTestCase {
    func testViewControllerCallsPresenterViewDidLoad() {
        // given
        let viewController = ProfileViewController()
        let presenter = ProfilePresenterSpy()

        viewController.presenter = presenter
        presenter.view = viewController

        // when
        _ = viewController.view

        // then
        XCTAssertTrue(presenter.viewDidLoadCalled)
    }
    func testPresenterUsesFallbackValuesForEmptyProfile() {
        // given
        let profile = Profile(
            username: "",
            name: "",
            loginName: "",
            bio: nil,
        )

        let profileService = ProfileServiceStub(profile: profile)
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(profileService: profileService)
        presenter.view = view

        // when
        presenter.viewDidLoad()

        // then
        XCTAssertEqual(view.name, "Имя не указано")
        XCTAssertEqual(view.loginName, "@неизвестный_пользователь")
        XCTAssertEqual(view.bio, "Профиль не заполнен")
    }
    
    func testPresenterUpdatesViewWithProfileValues() {
        // given
        let profile = Profile(
            username: "dmitry",
            name: "Dmitry",
            loginName: "@dmitry",
            bio: "Dmitry"
        )

        let profileService = ProfileServiceStub(profile: profile)
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(profileService: profileService)
        presenter.view = view

        // when
        presenter.viewDidLoad()

        // then
        XCTAssertTrue(view.updateProfileDetailsCalled)
        XCTAssertEqual(view.name, "Dmitry")
        XCTAssertEqual(view.loginName, "@dmitry")
        XCTAssertEqual(view.bio, "Dmitry")
    }
    
    func testPresenterDoesNotUpdateViewWhenProfileIsNil() {
        // given
        let profileService = ProfileServiceStub(profile: nil)
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(profileService: profileService)
        presenter.view = view

        // when
        presenter.viewDidLoad()

        // then
        XCTAssertFalse(view.updateProfileDetailsCalled)
    }
    
    func testPresenterUpdatesAvatar() {
        // given
        let profileService = ProfileServiceStub(profile: nil)

        let profileImageService = ProfileImageServiceStub(
            avatarURL: "https://example.com/avatar.jpg"
        )

        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(
            profileService: profileService,
            profileImageService: profileImageService
        )
        presenter.view = view

        // when
        presenter.didUpdateAvatar()

        // then
        XCTAssertTrue(view.updateAvatarCalled)
        XCTAssertEqual(
            view.avatarURL,
            URL(string: "https://example.com/avatar.jpg")
        )
    }
    
    func testPresenterDoesNotUpdateAvatarWhenURLIsNil() {
        // given
        let profileService = ProfileServiceStub(profile: nil)
        let profileImageService = ProfileImageServiceStub(avatarURL: nil)
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(
            profileService: profileService,
            profileImageService: profileImageService
        )
        presenter.view = view

        // when
        presenter.didUpdateAvatar()

        // then
        XCTAssertFalse(view.updateAvatarCalled)
    }
    
    func testPresenterUpdatesAvatarWhenNotificationReceived() {
        // given
        let profileService = ProfileServiceStub(profile: nil)

        let profileImageService = ProfileImageServiceStub(
            avatarURL: "https://example.com/avatar.jpg"
        )

        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(
            profileService: profileService,
            profileImageService: profileImageService
        )
        presenter.view = view

        presenter.viewDidLoad()

        // reset because viewDidLoad itself already calls didUpdateAvatar()
        view.updateAvatarCalled = false
        view.avatarURL = nil

        // when
        NotificationCenter.default.post(
            name: ProfileImageService.didChangeNotification,
            object: nil
        )

        // then
        XCTAssertTrue(view.updateAvatarCalled)
        XCTAssertEqual(
            view.avatarURL,
            URL(string: "https://example.com/avatar.jpg")
        )
    }
    
    func testPresenterCallsLogoutService() {
        // given
        let profileService = ProfileServiceStub(profile: nil)
        let profileImageService = ProfileImageServiceStub(avatarURL: nil)
        let logoutService = ProfileLogoutServiceSpy()
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(
            profileService: profileService,
            profileImageService: profileImageService,
            profileLogoutService: logoutService
        )
        presenter.view = view

        // when
        presenter.logout()

        // then
        XCTAssertTrue(logoutService.logoutCalled)
    }
    
    func testPresenterNotifiesViewAfterLogout() {
        // given
        let profileService = ProfileServiceStub(profile: nil)
        let profileImageService = ProfileImageServiceStub(avatarURL: nil)
        let logoutService = ProfileLogoutServiceSpy()
        let view = ProfileViewControllerSpy()

        let presenter = ProfilePresenter(
            profileService: profileService,
            profileImageService: profileImageService,
            profileLogoutService: logoutService
        )
        presenter.view = view

        let expectation = expectation(description: "View receives didLogout")

        // when
        presenter.logout()

        DispatchQueue.main.async {
            // then
            XCTAssertTrue(view.didLogoutCalled)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }
}

