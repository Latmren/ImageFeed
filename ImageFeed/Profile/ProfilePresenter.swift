//
//  ProfilePresenter.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.08.2026.
//

import Foundation

public protocol ProfilePresenterProtocol: AnyObject {
    var view: ProfileViewControllerProtocol? { get set }

    func viewDidLoad()
    func didUpdateAvatar()
    func logout()
}

final class ProfilePresenter: ProfilePresenterProtocol {

    weak var view: ProfileViewControllerProtocol?

    private let profileService: ProfileServiceProtocol
    private let profileImageService: ProfileImageServiceProtocol
    private let profileLogoutService: ProfileLogoutServiceProtocol

    private var profileImageServiceObserver: NSObjectProtocol?

    init(
        profileService: ProfileServiceProtocol = ProfileService.shared,
        profileImageService: ProfileImageServiceProtocol = ProfileImageService.shared,
        profileLogoutService: ProfileLogoutServiceProtocol = ProfileLogoutService.shared
    ) {
        self.profileService = profileService
        self.profileImageService = profileImageService
        self.profileLogoutService = profileLogoutService
    }

    deinit {
        if let profileImageServiceObserver {
            NotificationCenter.default.removeObserver(
                profileImageServiceObserver
            )
        }
    }

    func didUpdateAvatar() {
        if let avatarURLString = profileImageService.avatarURL,
            let avatarURL = URL(string: avatarURLString)
        {
            view?.updateAvatar(with: avatarURL)
        }
    }
    
    func logout() {
        profileLogoutService.logout { [weak self] in
            DispatchQueue.main.async {
                self?.view?.didLogout()
            }
        }
    }

    func viewDidLoad() {
        didUpdateAvatar()

        profileImageServiceObserver = NotificationCenter.default.addObserver(
            forName: ProfileImageService.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.didUpdateAvatar()
        }

        guard let profile = profileService.profile else {
            return
        }

        let name =
            profile.name.isEmpty
            ? "Имя не указано"
            : profile.name

        let loginName =
            profile.loginName.isEmpty
            ? "@неизвестный_пользователь"
            : profile.loginName

        let bio =
            (profile.bio?.isEmpty ?? true)
            ? "Профиль не заполнен"
            : profile.bio ?? ""

        view?.updateProfileDetails(
            name: name,
            loginName: loginName,
            bio: bio
        )
    }
}
