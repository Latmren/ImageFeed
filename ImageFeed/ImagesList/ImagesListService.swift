import Logging
//
//  ImagesListService.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 06.08.2026.
//
import UIKit

protocol ImagesListServiceProtocol {
    var photos: [Photo] { get }

    func fetchPhotosNextPage()

    func changeLike(
        photoId: String,
        isLike: Bool,
        _ completion: @escaping (Result<Void, Error>) -> Void
    )
}

struct Photo {
    let id: String
    let size: CGSize
    let createdAt: Date?
    let welcomeDescription: String?
    let thumbImageURLString: String
    let largeImageURLString: String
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
    let full: String
    let thumb: String
}

final class ImagesListService {

    static let shared = ImagesListService()
    private init() {}

    static let didChangeNotification = Notification.Name(
        "ImagesListServiceDidChange"
    )

    private let logger = Logger(label: "ImagesListService")

    private var task: URLSessionTask?
    private let urlSession = URLSession.shared

    private let tokenStorage = OAuth2TokenStorage.shared
    private(set) var photos: [Photo] = []

    private var lastLoadedPage: Int?

    func cleanPhotos() {
        photos.removeAll()
    }

    func fetchPhotosNextPage() {
        let nextPage = (lastLoadedPage ?? 0) + 1

        guard task == nil else { return }

        guard let pageRequest = makePageRequest(page: nextPage) else {
            logger.error(
                "Failed to fetch photos",
                metadata: [
                    "error": "Invalid Request",
                    "page": "\(nextPage)",
                ]
            )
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
                        size: .init(
                            width: photoResult.width,
                            height: photoResult.height
                        ),
                        createdAt: photoResult.createdAt,
                        welcomeDescription: photoResult.description,
                        thumbImageURLString: photoResult.urls.thumb,
                        largeImageURLString: photoResult.urls.full,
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
                logger.error(
                    "Failed to fetch photos",
                    metadata: [
                        "error": "\(error)",
                        "page": "\(nextPage)",
                    ]
                )
            }
        }

        self.task = task
        task.resume()
    }

    private func makePageRequest(page: Int) -> URLRequest? {
        guard
            let url = URL(
                string: "https://api.unsplash.com/photos?page=\(page)"
            )
        else {
            logger.error(
                "Failed to create photos URL",
                metadata: [
                    "page": "\(page)"
                ]
            )
            return nil
        }

        guard let token = tokenStorage.token else {
            logger.error(
                "OAuth token is missing",
                metadata: [
                    "page": "\(page)"
                ]
            )
            return nil
        }

        var request = URLRequest(url: url)
        request.httpMethod = HTTPMethod.get.rawValue
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    func changeLike(
        photoId: String,
        isLike: Bool,
        _ completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard
            let url = URL(
                string: "https://api.unsplash.com/photos/\(photoId)/like"
            )
        else {
            logger.error(
                "Failed to create like URL",
                metadata: [
                    "photoId": "\(photoId)",
                    "isLike": "\(isLike)",
                ]
            )

            completion(.failure(NetworkError.invalidRequest))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod =
            isLike
            ? HTTPMethod.post.rawValue
            : HTTPMethod.delete.rawValue

        guard let token = tokenStorage.token else {
            logger.error(
                "OAuth token is missing",
                metadata: [
                    "photoId": "\(photoId)",
                    "isLike": "\(isLike)",
                ]
            )

            completion(.failure(NetworkError.invalidRequest))
            return
        }

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        let likeTask = urlSession.data(for: request) { [weak self] result in
            guard let self else { return }

            switch result {
            case .success:
                if let index = self.photos.firstIndex(where: {
                    $0.id == photoId
                }) {
                    let photo = self.photos[index]
                    let newPhoto = Photo(
                        id: photo.id,
                        size: photo.size,
                        createdAt: photo.createdAt,
                        welcomeDescription: photo.welcomeDescription,
                        thumbImageURLString: photo.thumbImageURLString,
                        largeImageURLString: photo.largeImageURLString,
                        isLiked: isLike
                    )
                    self.photos[index] = newPhoto
                }
                completion(.success(()))

            case .failure(let error):
                logger.error(
                    "Failed to change like",
                    metadata: [
                        "error": "\(error)",
                        "photoId": "\(photoId)",
                        "isLike": "\(isLike)",
                    ]
                )
                completion(.failure(error))
            }
        }
        likeTask.resume()

    }

}

extension ImagesListService: ImagesListServiceProtocol {}
