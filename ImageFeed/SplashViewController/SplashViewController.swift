//
//  SplashViewController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 24.06.2026.
//

import Logging
import UIKit

final class SplashViewController: UIViewController {
    private lazy var logoView = UIImageView()

    private let profileService = ProfileService.shared
    private let storage = OAuth2TokenStorage.shared

    private let logger = Logger(label: "SplashViewController")

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        //storage.token = nil   //для проверки AuthViewController
        splashViewInitialize()

        if let token = storage.token {
            fetchProfile(token: token)
        } else {
            presentAuthViewController()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        setNeedsStatusBarAppearanceUpdate()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        .lightContent
    }

    private func switchToTabBarController() {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }

        guard let window else {
            assertionFailure("Invalid window configuration")
            return
        }

        let tabBarController = TabBarController()

        window.rootViewController = tabBarController
    }
}

extension SplashViewController: AuthViewControllerDelegate {
    func didAuthenticate(_ vc: AuthViewController) {
        vc.dismiss(animated: true)

        guard let token = storage.token else {
            logger.error("Authentication completed but OAuth token is missing")
            return
        }
        
        fetchProfile(token: token)
    }

    private func fetchProfile(token: String) {
        UIBlockingProgressHUD.show()
        profileService.fetchProfile(token) { [weak self] result in
            UIBlockingProgressHUD.dismiss()

            guard let self else { return }

            switch result {
            case .success(let profile):
                ProfileImageService.shared.fetchProfileImageURL(
                    username: profile.username
                ) { _ in }
                self.switchToTabBarController()
            case .failure(let error):
                self.logger.error(
                    "Failed to load profile",
                    metadata: [
                        "error": "\(error)"
                    ]
                )
            }

        }
    }
}

extension SplashViewController {

    private func presentAuthViewController() {
        let storyboard = UIStoryboard(name: "Main", bundle: .main)

        guard
            let authViewController = storyboard.instantiateViewController(
                withIdentifier: "AuthViewController"
            ) as? AuthViewController
        else {
            assertionFailure(
                "Не удалось найти AuthViewController по идентификатору"
            )
            return
        }
        authViewController.delegate = self
        authViewController.modalPresentationStyle = .fullScreen
        present(authViewController, animated: true)
    }

    private func splashViewInitialize() {
        view.backgroundColor = .ypBlack
        logoInitialize()
        setupConstraints()
    }

    private func logoInitialize() {
        let logoImage = UIImage(resource: .splashScreenLogo)
        let logoView = UIImageView(image: logoImage)

        view.addSubview(logoView)
        logoView.translatesAutoresizingMaskIntoConstraints = false
        self.logoView = logoView

    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            logoView.widthAnchor.constraint(equalToConstant: 75),
            logoView.heightAnchor.constraint(
                equalToConstant: 77.68
            ),
            logoView.centerYAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.centerYAnchor

            ),
            logoView.centerXAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.centerXAnchor
            ),
        ])
    }

}
