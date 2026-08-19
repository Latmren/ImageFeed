//
//  ProfileService.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 29.06.2026.
//

import Foundation
import Logging

struct ProfileResult: Codable {
    let username: String
    let firstName: String
    let lastName: String
    let bio: String?
}

struct Profile {
    let username: String
    let name: String
    let loginName: String
    let bio: String?

}

protocol ProfileServiceProtocol {
    var profile: Profile? { get }
}

final class ProfileService {

    static let shared = ProfileService()
    private let logger = Logger(label: "ProfileService")

    private init() {}

    private var task: URLSessionTask?
    private let urlSession = URLSession.shared
    private(set) var profile: Profile?

    func cleanProfile() {
        profile = nil
    }

    func fetchProfile(
        _ token: String,
        completion: @escaping (Result<Profile, Error>) -> Void
    ) {
        task?.cancel()

        guard let request = makeProfileRequest(token: token) else {
            logger.error("Failed to create profile request")
            completion(.failure(URLError(.badURL)))
            return
        }

        let task = urlSession.objectTask(for: request) {
            [weak self] (result: Result<ProfileResult, Error>) in
            
            guard let self else { return }

            defer {
                self.task = nil
            }

            switch result {
            case .success(let profileResult):
                let profile = Profile(
                    username: profileResult.username,
                    name:
                        "\(profileResult.firstName) \(profileResult.lastName)",
                    loginName: "@\(profileResult.username)",
                    bio: profileResult.bio
                )
                self.profile = profile
                completion(.success(profile))

            case .failure(let error):
                self.logger.error(
                    "Failed to fetch profile",
                    metadata: [
                        "error": "\(error)"
                    ]
                )
                completion(.failure(error))
            }
        }

        self.task = task
        task.resume()

    }

    private func makeProfileRequest(token: String) -> URLRequest? {
        guard let url = URL(string: "https://api.unsplash.com/me") else {
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.get.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }
}

extension ProfileService: ProfileServiceProtocol {

}
