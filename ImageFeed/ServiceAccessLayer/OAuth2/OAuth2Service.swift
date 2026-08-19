//
//  OAuth2Service.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 22.06.2026.
//

import Logging
import UIKit

enum AuthServiceError: Error {
    case invalidRequest
}

final class OAuth2Service {
    static let shared = OAuth2Service()

    private let tokenStorage = OAuth2TokenStorage.shared

    private let logger = Logger(label: "OAuth2Service")

    private var oAuthTokenTask: URLSessionTask?
    private var lastCode: String?

    private(set) var authToken: String? {
        get {
            return tokenStorage.token
        }
        set {
            tokenStorage.token = newValue
        }
    }

    private init() {}

    func fetchOAuthToken(
        _ code: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        assert(Thread.isMainThread)

        guard lastCode != code else {
            completion(.failure(AuthServiceError.invalidRequest))
            return
        }

        oAuthTokenTask?.cancel()
        lastCode = code

        guard let request = makeOAuthTokenRequest(code: code) else {
            logger.error("Failed to create OAuth token request")
            completion(.failure(URLError(.badURL)))
            return
        }

        let task = URLSession.shared.objectTask(for: request) {
            [weak self] (result: Result<OAuthTokenResponseBody, Error>) in
            UIBlockingProgressHUD.dismiss()

            guard let self = self else { return }

            defer {
                self.oAuthTokenTask = nil
                self.lastCode = nil
            }

            switch result {
            case .success(let data):
                let authorizationToken = data.accessToken
                self.tokenStorage.token = authorizationToken
                completion(.success(authorizationToken))
            case .failure(let error):
                self.logger.error(
                    "Failed to fetch OAuth token",
                    metadata: [
                        "error": "\(error)"
                    ]
                )
                completion(.failure(error))
            }

        }
        oAuthTokenTask = task
        task.resume()
    }

    private func makeOAuthTokenRequest(code: String) -> URLRequest? {
        guard
            var urlComponents = URLComponents(
                string: "https://unsplash.com/oauth/token"
            )
        else {
            assertionFailure(
                "Error in OAuth2Service: Invalid URL, missing scheme or host"
            )
            return nil
        }

        urlComponents.queryItems = [
            URLQueryItem(name: "client_id", value: Constants.accessKey),
            URLQueryItem(name: "client_secret", value: Constants.secretKey),
            URLQueryItem(name: "redirect_uri", value: Constants.redirectURI),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "grant_type", value: "authorization_code"),
        ]

        guard let authTokenUrl = urlComponents.url else {
            assertionFailure(
                "Error in OAuth2Service: Invalid URL, missing query items"
            )
            return nil
        }

        var request = URLRequest(url: authTokenUrl)
        request.httpMethod = HTTPMethod.post.rawValue
        return request
    }
}
