//
//  ImagesListPresenter.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.08.2026.
//

import Foundation
import Logging

protocol ImagesListPresenterProtocol: AnyObject {
    var view: ImagesListViewControllerProtocol? { get set }

    func viewDidLoad()
    func fetchNextPage()
    func changeLike(at index: Int)
}

final class ImagesListPresenter: ImagesListPresenterProtocol {
    weak var view: ImagesListViewControllerProtocol?

    private var imagesListServiceObserver: NSObjectProtocol?

    private let imagesListService: ImagesListServiceProtocol

    private let logger = Logger(label: "ImagesListPresenter")

    init(
        imagesListService: ImagesListServiceProtocol = ImagesListService.shared
    ) {
        self.imagesListService = imagesListService
    }

    deinit {
        if let imagesListServiceObserver {
            NotificationCenter.default.removeObserver(
                imagesListServiceObserver
            )
        }
    }

    func viewDidLoad() {
        imagesListServiceObserver = NotificationCenter.default.addObserver(
            forName: ImagesListService.didChangeNotification,
            object: imagesListService,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }

            self.view?.updateTableViewAnimated(
                with: self.imagesListService.photos
            )
        }
        fetchNextPage()
    }

    func fetchNextPage() {
        imagesListService.fetchPhotosNextPage()
    }

    func changeLike(at index: Int) {
        let photo = imagesListService.photos[index]

        view?.setLikeProgressVisible(true)

        imagesListService.changeLike(
            photoId: photo.id,
            isLike: !photo.isLiked
        ) { [weak self] result in
            guard let self else { return }

            DispatchQueue.main.async {
                defer {
                    self.view?.setLikeProgressVisible(false)
                }

                switch result {
                case .success:
                    let updatedPhoto = self.imagesListService.photos[index]
                    self.view?.updateLike(
                        at: index,
                        with: updatedPhoto
                    )

                case .failure(let error):
                    self.logger.error(
                        "Failed to change like",
                        metadata: [
                            "error": "\(error)"
                        ]
                    )
                }
            }
        }
    }
}
