//
//  Constants.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 09.06.2026.
//

import Foundation

enum Constants {
    static let accessKey = "tn0n7QVZUYlPpZpelajcBlCrE1llyTEiE8RFHvVgbrI"
    static let secretKey = "zWoJYnCyGg0LiSKs-lKr2Rx0PCGo7OqEmhvamGQAZv8"
    static let redirectURI = "urn:ietf:wg:oauth:2.0:oob"
    static let accessScope = "public+read_user+write_likes"

    static let defaultBaseURLString = "https://api.unsplash.com"
    static let unsplashAuthorizeURLString =
        "https://unsplash.com/oauth/authorize"
}

struct AuthConfiguration {
    let accessKey: String
    let secretKey: String
    let redirectURI: String
    let accessScope: String
    let defaultBaseURLString: String
    let authURLString: String

    init(
        accessKey: String,
        secretKey: String,
        redirectURI: String,
        accessScope: String,
        authURLString: String,
        defaultBaseURLString: String
    ) {
        self.accessKey = accessKey
        self.secretKey = secretKey
        self.redirectURI = redirectURI
        self.accessScope = accessScope
        self.defaultBaseURLString = defaultBaseURLString
        self.authURLString = authURLString
    }

    static var standard: AuthConfiguration {
        return AuthConfiguration(
            accessKey: Constants.accessKey,
            secretKey: Constants.secretKey,
            redirectURI: Constants.redirectURI,
            accessScope: Constants.accessScope,
            authURLString: Constants.unsplashAuthorizeURLString,
            defaultBaseURLString: Constants.defaultBaseURLString
        )
    }
}
