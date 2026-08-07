//
//  ImagesListService.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 06.08.2026.
//
import UIKit

struct Photo {
    let id: String
    let size: CGSize
    let createdAt: Date?
    let welcomeDescription: String?
    let thumbImageURL: String
    let largeImageURL: String
    let isLiked: Bool
}

struct PhotoResult: Codable {
    let id: String
    let createdAt: Date?
    let width: Int
    let height: Int
    let likedByUser: Bool
    let description: String?
    let urls: UrlsResult
}

struct UrlsResult: Codable {
    let large: String
    let thumb: String
}

final class ImagesListService {

    static let shared = ImagesListService()
    private init() {}

    static let didChangeNotification = Notification.Name(
        "ImagesListServiceDidChange"
    )

    private var task: URLSessionTask?
    private let urlSession = URLSession.shared

    private let tokenStorage = OAuth2TokenStorage.shared
    private(set) var photos: [Photo] = []

    private var lastLoadedPage: Int?

    // ...

    func fetchPhotosNextPage() {
        let nextPage = (lastLoadedPage ?? 0) + 1
        
        guard task == nil else { return }

        guard let pageRequest = makePageRequest(page: nextPage) else {
            print("[ImagesListService]: Failed to create page \(nextPage) request")
            return
        }

        let task = urlSession.objectTask(for: pageRequest) {
            [weak self] (result: Result<[PhotoResult], Error>) in
            guard let self else { return }
            
            defer {
                self.task = nil
            }
            
            switch result {
            case .success(let photoResults):
                let newPhotos = photoResults.map { photoResult in
                    Photo(
                        id: photoResult.id,
                        size: .init(width: photoResult.width, height: photoResult.height),
                        createdAt: photoResult.createdAt,
                        welcomeDescription: photoResult.description,
                        thumbImageURL: photoResult.urls.thumb,
                        largeImageURL: photoResult.urls.large,
                        isLiked: photoResult.likedByUser,
                    )
                }
                self.photos.append(contentsOf: newPhotos)
                self.lastLoadedPage = nextPage

                NotificationCenter.default.post(
                    name: ImagesListService.didChangeNotification,
                    object: self
                )

            case .failure(let error):
                print(
                    "[fetchPhotosNextPage]: Ошибка запроса: \(error.localizedDescription)"
                )
            }
        }

        self.task = task
        task.resume()
    }

    private func makePageRequest(page: Int) -> URLRequest? {
        guard
            let url = URL(string: "https://api.unsplash.com/photos?page=\(page)")
        else {
            print("[ImagesListService]: Failed to create photos URL")
            return nil
        }
        
        guard let token = tokenStorage.token else {
            print("[ImagesListService]: OAuth token is missing")
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

}
