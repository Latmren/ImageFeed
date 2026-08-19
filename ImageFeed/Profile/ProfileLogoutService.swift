//
//  ProfileLogoutService.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 11.08.2026.
//

import Foundation
import WebKit

protocol ProfileLogoutServiceProtocol {
    func logout(completion: @escaping () -> Void)
}

final class ProfileLogoutService {
    static let shared = ProfileLogoutService()

    private init() {}

    func logout(completion: @escaping () -> Void) {
        OAuth2TokenStorage.shared.token = nil

        ProfileService.shared.cleanProfile()
        ProfileImageService.shared.cleanImage()
        ImagesListService.shared.cleanPhotos()

        cleanCookies {
            completion()
        }

    }

    private func cleanCookies(completion: @escaping () -> Void) {
        // Очищаем все куки из хранилища
        HTTPCookieStorage.shared.removeCookies(since: Date.distantPast)
        // Запрашиваем все данные из локального хранилища
        WKWebsiteDataStore.default().fetchDataRecords(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes()
        ) { records in
            // Массив полученных записей удаляем из хранилища
            records.forEach { record in
                WKWebsiteDataStore.default().removeData(
                    ofTypes: record.dataTypes,
                    for: [record],
                    completionHandler: {}
                )
            }
            completion()
        }
    }
}

extension ProfileLogoutService: ProfileLogoutServiceProtocol {}
