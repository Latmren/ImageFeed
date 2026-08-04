//
//  OAuth2TokenStorage.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 23.06.2026.
//

import Foundation
import SwiftKeychainWrapper

final class OAuth2TokenStorage {
    static let shared = OAuth2TokenStorage()
    private init() {}

    private let tokenKey = "token"

    var token: String? {
        get {
            return KeychainWrapper.standard.string(forKey: tokenKey) ?? nil
        }
        set {
            if let token = newValue {
                KeychainWrapper.standard.set(token, forKey: tokenKey)
            } else {
                KeychainWrapper.standard.removeObject(forKey: tokenKey)
            }
        }
    }
}
