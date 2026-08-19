//
//  ProfileImageService.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 06.07.2026.
//

import Foundation
import Logging

struct ProfileImage: Codable {
    let small: String
    let medium: String
    let large: String
}

struct UserResult: Codable {
    let profileImage: ProfileImage
}

protocol ProfileImageServiceProtocol {
    var avatarURL: String? { get }
}

final class ProfileImageService {
    static let shared = ProfileImageService()
    private init() {}

    static let didChangeNotification = Notification.Name(
        "ProfileImageProviderDidChange"
    )

    private var task: URLSessionTask?
    private let urlSession = URLSession.shared
    private(set) var avatarURL: String?
    private let tokenStorage = OAuth2TokenStorage.shared

    private let logger = Logger(label: "ProfileImageService")

    func cleanImage() {
        avatarURL = nil
    }

    func fetchProfileImageURL(
        username: String,
        _ completion: @escaping (Result<String, Error>) -> Void
    ) {
        task?.cancel()
        guard let token = tokenStorage.token else {
            logger.error(
                "OAuth token is missing",
                metadata: [
                    "username": "\(username)"
                ]
            )
            completion(
                .failure(
                    NSError(
                        domain: "ProfileImageService",
                        code: 401,
                        userInfo: [
                            NSLocalizedDescriptionKey:
                                "Authorization token missing"
                        ]
                    )
                )
            )
            return
        }

        guard
            let imageRequest = makeProfileImageRequest(
                username: username,
                token: token
            )
        else {
            logger.error(
                "Failed to create profile image request",
                metadata: [
                    "username": "\(username)"
                ]
            )

            completion(.failure(URLError(.badURL)))
            return
        }

        let task = urlSession.objectTask(for: imageRequest) {
            [weak self] (result: Result<UserResult, Error>) in
            switch result {
            case .success(let userResult):
                guard let self else { return }

                let profileImageURL = userResult.profileImage.large
                self.avatarURL = profileImageURL
                completion(.success(profileImageURL))

                NotificationCenter.default
                    .post(
                        name: ProfileImageService.didChangeNotification,
                        object: self,
                        userInfo: ["URL": profileImageURL]
                    )

            case .failure(let error):
                self?.logger.error(
                    "Failed to fetch profile image URL",
                    metadata: [
                        "error": "\(error)",
                        "username": "\(username)",
                    ]
                )
                completion(.failure(error))
            }
        }

        self.task = task
        task.resume()
    }

    private func makeProfileImageRequest(username: String, token: String)
        -> URLRequest?
    {
        guard
            let url = URL(string: "https://api.unsplash.com/users/\(username)")
        else {
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.get.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }
}

extension ProfileImageService: ProfileImageServiceProtocol {}
