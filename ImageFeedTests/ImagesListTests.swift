//
//  ImagesListTests.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.08.2026.
//

import XCTest

@testable import ImageFeed

final class ImagesListViewControllerSpy: ImagesListViewControllerProtocol {
    var presenter: ImagesListPresenterProtocol?

    var updateTableViewAnimatedCalled = false

    var progressValues: [Bool] = []

    var updateLikeCalled = false
    var updatedIndex: Int?
    var updatedPhoto: Photo?

    func updateTableViewAnimated(with photos: [Photo]) {
        updateTableViewAnimatedCalled = true
    }

    func setLikeProgressVisible(_ isVisible: Bool) {
        progressValues.append(isVisible)
    }

    func updateLike(at index: Int, with photo: Photo) {
        updateLikeCalled = true
        updatedIndex = index
        updatedPhoto = photo
    }
}

final class ImagesListPresenterSpy: ImagesListPresenterProtocol {
    var view: ImagesListViewControllerProtocol?

    var viewDidLoadCalled = false
    var fetchNextPageCalled = false

    func viewDidLoad() {
        viewDidLoadCalled = true
    }

    func fetchNextPage() {
        fetchNextPageCalled = true
    }

    func changeLike(at index: Int) {
    }
}

final class ImagesListServiceSpy: ImagesListServiceProtocol {
    var photos: [Photo]

    var fetchPhotosNextPageCalled = false

    var changeLikeCalled = false
    var receivedPhotoId: String?
    var receivedIsLike: Bool?

    var photosAfterChangeLike: [Photo]?
    var changeLikeResult: Result<Void, Error> = .success(())

    init(photos: [Photo] = []) {
        self.photos = photos
    }

    func fetchPhotosNextPage() {
        fetchPhotosNextPageCalled = true
    }

    func changeLike(
        photoId: String,
        isLike: Bool,
        _ completion: @escaping (Result<Void, Error>) -> Void
    ) {
        changeLikeCalled = true
        receivedPhotoId = photoId
        receivedIsLike = isLike

        if let photosAfterChangeLike {
            photos = photosAfterChangeLike
        }

        completion(changeLikeResult)
    }
}

@MainActor
final class ImagesListTests: XCTestCase {
    func testViewControllerCallsPresenterViewDidLoad() {
        // given
        let viewController = ImagesListViewController()
        let presenter = ImagesListPresenterSpy()

        viewController.presenter = presenter
        presenter.view = viewController

        // when
        _ = viewController.view

        // then
        XCTAssertTrue(presenter.viewDidLoadCalled)
    }

    func testPresenterFetchesNextPageOnViewDidLoad() {
        // given
        let service = ImagesListServiceSpy()
        let presenter = ImagesListPresenter(
            imagesListService: service
        )

        // when
        presenter.viewDidLoad()

        // then
        XCTAssertTrue(service.fetchPhotosNextPageCalled)
    }
    
    func testPresenterChangesLikeToOppositeValue() {
        // given
        let service = ImagesListServiceSpy(
            photos: [makePhoto(isLiked: false)]
        )

        let presenter = ImagesListPresenter(
            imagesListService: service
        )

        // when
        presenter.changeLike(at: 0)

        // then
        XCTAssertTrue(service.changeLikeCalled)
        XCTAssertEqual(service.receivedPhotoId, "1")
        XCTAssertEqual(service.receivedIsLike, true)
    }
    
    func testPresenterShowsAndHidesLikeProgress() {
        // given
        let photo = makePhoto(isLiked: false)

        let service = ImagesListServiceSpy(photos: [photo])
        service.photosAfterChangeLike = [
            makePhoto(isLiked: true)
        ]

        let view = ImagesListViewControllerSpy()

        let presenter = ImagesListPresenter(
            imagesListService: service
        )
        presenter.view = view

        let expectation = expectation(
            description: "Like request finished"
        )

        // when
        presenter.changeLike(at: 0)

        DispatchQueue.main.async {
            // then
            XCTAssertEqual(
                view.progressValues,
                [true, false]
            )

            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }
    
    func testPresenterUpdatesViewAfterSuccessfulLike() {
        // given
        let service = ImagesListServiceSpy(
            photos: [makePhoto(isLiked: false)]
        )

        service.photosAfterChangeLike = [
            makePhoto(isLiked: true)
        ]

        let view = ImagesListViewControllerSpy()

        let presenter = ImagesListPresenter(
            imagesListService: service
        )
        presenter.view = view

        let expectation = expectation(
            description: "View updated"
        )

        // when
        presenter.changeLike(at: 0)

        DispatchQueue.main.async {
            // then
            XCTAssertTrue(view.updateLikeCalled)
            XCTAssertEqual(view.updatedIndex, 0)
            XCTAssertEqual(
                view.updatedPhoto?.isLiked,
                true
            )

            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }
    
    func testPresenterHidesProgressAndDoesNotUpdateViewWhenLikeFails() {
        // given
        let service = ImagesListServiceSpy(
            photos: [makePhoto()]
        )
        service.changeLikeResult = .failure(NetworkError.invalidRequest)

        let view = ImagesListViewControllerSpy()

        let presenter = ImagesListPresenter(
            imagesListService: service
        )
        presenter.view = view

        let expectation = expectation(
            description: "Like request failed"
        )

        // when
        presenter.changeLike(at: 0)

        DispatchQueue.main.async {
            // then
            XCTAssertEqual(view.progressValues, [true, false])
            XCTAssertFalse(view.updateLikeCalled)

            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 1)
    }
    
    private func makePhoto(
        id: String = "1",
        isLiked: Bool = false
    ) -> Photo {
        Photo(
            id: id,
            size: CGSize(width: 1, height: 1),
            createdAt: nil,
            welcomeDescription: nil,
            thumbImageURLString: "",
            largeImageURLString: "",
            isLiked: isLiked
        )
    }

}
