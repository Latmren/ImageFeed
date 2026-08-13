//
//  ProfileViewController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 09.05.2026.
//

import Kingfisher
import UIKit

final class ProfileViewController: UIViewController {
    // MARK: - Properties
    private lazy var userPicView = UIImageView()
    private lazy var userNameLabel = UILabel()
    private lazy var userLoginNameLabel = UILabel()
    private lazy var userDescriptionLabel = UILabel()
    private lazy var logoutButton = UIButton()

    private let tokenStorage = OAuth2TokenStorage.shared

    private var profileImageServiceObserver: NSObjectProtocol?

    private(set) var authToken: String? {
        get {
            tokenStorage.token
        }
        set {
            tokenStorage.token = newValue
        }
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()

        profileViewInitialize()

        if let profile = ProfileService.shared.profile {
            updateProfileDetails(with: profile)
        }
        profileImageServiceObserver = NotificationCenter.default
            .addObserver(
                forName: ProfileImageService.didChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                guard let self = self else { return }
                self.updateAvatar()
            }
        updateAvatar()

    }

    // MARK: - Private Methods

    private func updateAvatar() {
        guard
            let profileImageURL = ProfileImageService.shared.avatarURL,
            let url = URL(string: profileImageURL)
        else { return }

        print("imageUrl: \(url)")

        let processor = RoundCornerImageProcessor(cornerRadius: 35)
        userPicView.kf.indicatorType = .activity
        userPicView.kf.setImage(
            with: url,
            placeholder: UIImage(resource: .userpic),
            options: [
                .processor(processor),
                .scaleFactor(UIScreen.main.scale),
                .cacheOriginalImage,
                .forceRefresh,
            ]
        ) { result in

            switch result {

            case .success(let value):

                print(value.image)

                print(value.cacheType)

                print(value.source)

            case .failure(let error):
                print(error)
            }
        }
    }

    private func updateProfileDetails(with profile: Profile) {
        userNameLabel.text =
            profile.name.isEmpty
            ? "Имя не указано"
            : profile.name
        userLoginNameLabel.text =
            profile.loginName.isEmpty
            ? "@неизвестный_пользователь"
            : profile.loginName
        userDescriptionLabel.text =
            (profile.bio?.isEmpty ?? true)
            ? "Профиль не заполнен"
            : profile.bio
    }

    private func profileViewInitialize() {
        view.backgroundColor = .ypBlack
        userPicInitialize()
        userNameLabelInitialize()
        userLoginNameLabelInitialize()
        userDescriptionLabelInitialize()
        logoutButtonInitialize()
        setupConstraints()
    }

    private func userPicInitialize() {
        let profileImage = UIImage(resource: .userpic)
        let userPicView = UIImageView(image: profileImage)

        view.addSubview(userPicView)
        userPicView.translatesAutoresizingMaskIntoConstraints = false
        self.userPicView = userPicView

    }

    private func userNameLabelInitialize() {
        let userNameLabel = UILabel()
        userNameLabel.textColor = .ypWhite
        userNameLabel.font = .systemFont(ofSize: 23, weight: .bold)

        view.addSubview(userNameLabel)
        userNameLabel.translatesAutoresizingMaskIntoConstraints = false
        self.userNameLabel = userNameLabel

    }

    private func userLoginNameLabelInitialize() {
        let userLoginNameLabel = UILabel()
        userLoginNameLabel.textColor = .ypGray
        userLoginNameLabel.font = .systemFont(ofSize: 13, weight: .regular)

        view.addSubview(userLoginNameLabel)
        userLoginNameLabel.translatesAutoresizingMaskIntoConstraints = false
        self.userLoginNameLabel = userLoginNameLabel
    }

    private func userDescriptionLabelInitialize() {
        let userDescriptionLabel = UILabel()
        userDescriptionLabel.textColor = .ypWhite
        userDescriptionLabel.font = .systemFont(ofSize: 13, weight: .regular)

        view.addSubview(userDescriptionLabel)
        userDescriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        self.userDescriptionLabel = userDescriptionLabel
    }

    private func logoutButtonInitialize() {
        let logoutImage = UIImage(resource: .exit)

        let logoutButton = UIButton()
        logoutButton.setImage(logoutImage, for: .normal)
        logoutButton.tintColor = .red

        logoutButton.addTarget(
            self,
            action: #selector(logoutButtonTapped),
            for: .touchUpInside
        )

        view.addSubview(logoutButton)
        logoutButton.translatesAutoresizingMaskIntoConstraints = false
        self.logoutButton = logoutButton

    }

    @objc private func logoutButtonTapped() {
        let alert = UIAlertController(
            title: "Пока, пока!",
            message: "Уверены, что хотите выйти?",
            preferredStyle: .alert
        )

        let cancelAction = UIAlertAction(
            title: "Нет",
            style: .cancel
        )

        let logoutAction = UIAlertAction(
            title: "Да",
            style: .destructive
        ) { [weak self] _ in
            guard let self else { return }
            ProfileLogoutService.shared.logout {
                DispatchQueue.main.async {
                    guard let window = self.view.window else { return }

                    let splashViewController = SplashViewController()
                    window.rootViewController = splashViewController
                }
            }
        }

        alert.addAction(logoutAction)
        alert.addAction(cancelAction)
        

        present(alert, animated: true)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            userPicView.widthAnchor.constraint(equalToConstant: 70),
            userPicView.heightAnchor.constraint(
                equalTo: userPicView.widthAnchor
            ),
            userPicView.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 32
            ),
            userPicView.leadingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.leadingAnchor,
                constant: 16
            ),

            userNameLabel.topAnchor.constraint(
                equalTo: userPicView.bottomAnchor,
                constant: 8
            ),
            userNameLabel.leadingAnchor.constraint(
                equalTo: userPicView.leadingAnchor
            ),

            userLoginNameLabel.topAnchor.constraint(
                equalTo: userNameLabel.bottomAnchor,
                constant: 8
            ),
            userLoginNameLabel.leadingAnchor.constraint(
                equalTo: userNameLabel.leadingAnchor
            ),

            userDescriptionLabel.topAnchor.constraint(
                equalTo: userLoginNameLabel.bottomAnchor,
                constant: 8
            ),
            userDescriptionLabel.leadingAnchor.constraint(
                equalTo: userNameLabel.leadingAnchor
            ),

            logoutButton.centerYAnchor.constraint(
                equalTo: userPicView.centerYAnchor
            ),
            logoutButton.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -16
            ),
        ])
    }
}
