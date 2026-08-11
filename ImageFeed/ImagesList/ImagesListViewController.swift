//
//  ImagesListViewController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.04.2026.
//

import Kingfisher
import UIKit

final class ImagesListViewController: UIViewController {

    // MARK: - UI

    private let tableView = UITableView(
        frame: .zero,
        style: .plain
    )

    // MARK: - Properties

    private let imagesListService = ImagesListService.shared

    private var photos: [Photo] = []
    private var imagesListServiceObserver: NSObjectProtocol?

    private lazy var dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupViews()
        setupConstraints()
        configTableView()

        imagesListServiceObserver = NotificationCenter.default.addObserver(
            forName: ImagesListService.didChangeNotification,
            object: imagesListService,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }

            updateTableViewAnimated()
        }

        imagesListService.fetchPhotosNextPage()
    }

}

// MARK: - UITableViewDelegate

extension ImagesListViewController: UITableViewDelegate {
    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        let photo = photos[indexPath.row]
        let imageURL = URL(string: photo.largeImageURL)

        let viewController = SingleImageViewController()
        //viewController.modalPresentationStyle = .fullScreen
        viewController.imageURL = imageURL
        viewController.imageSize = photo.size

        present(viewController, animated: true)
    }
}

extension ImagesListViewController: ImagesListCellDelegate {
    func imageListCellDidTapLike(_ cell: ImagesListCell) {
        guard let indexPath = tableView.indexPath(for: cell) else { return }
        let photo = photos[indexPath.row]

        UIBlockingProgressHUD.show()
        imagesListService.changeLike(
            photoId: photo.id,
            isLike: !photo.isLiked
        ) { result in
            defer {
                UIBlockingProgressHUD.dismiss()
            }
            switch result {
            case .success:
                self.photos[indexPath.row] =
                    self.imagesListService.photos[indexPath.row]

                cell.setIsLiked(self.photos[indexPath.row].isLiked)

            case .failure(let error):
                print(error)
            }
        }
    }
}

// MARK: - UITableViewDataSource

extension ImagesListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int)
        -> Int
    {
        return photos.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath)
        -> UITableViewCell
    {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: ImagesListCell.reuseIdentifier,
            for: indexPath
        )

        guard let imageListCell = cell as? ImagesListCell else {
            return UITableViewCell()
        }

        imageListCell.delegate = self
        configCell(for: imageListCell, with: indexPath)

        return imageListCell
    }

    func tableView(
        _ tableView: UITableView,
        heightForRowAt indexPath: IndexPath
    ) -> CGFloat {
        let photo = photos[indexPath.row]

        let sideInsets = 16.0
        let topBottomInsets = 4.0

        let imageViewWidth = tableView.bounds.width - sideInsets * 2

        let aspect = photo.size.width / imageViewWidth
        let height = photo.size.height / aspect

        return height + 2 * topBottomInsets
    }
    func tableView(
        _ tableView: UITableView,
        willDisplay cell: UITableViewCell,
        forRowAt indexPath: IndexPath
    ) {
        let isLastRow = indexPath.row + 1 == imagesListService.photos.count

        if isLastRow {
            imagesListService.fetchPhotosNextPage()
        }
    }
}

// MARK: - Private Methods

extension ImagesListViewController {

    private func updateTableViewAnimated() {
        let oldCount = photos.count
        let newCount = imagesListService.photos.count
        photos = imagesListService.photos
        if oldCount != newCount {
            tableView.performBatchUpdates {
                let indexPaths = (oldCount..<newCount).map { i in
                    IndexPath(row: i, section: 0)
                }
                tableView.insertRows(at: indexPaths, with: .automatic)
            } completion: { _ in
            }
        }
    }

    func configCell(for cell: ImagesListCell, with indexPath: IndexPath) {
        let photo = photos[indexPath.row]
        let imageURL = URL(string: photo.thumbImageURL)

        cell.cellImage.kf.indicatorType = .activity

        cell.cellImage.kf.setImage(
            with: imageURL,
            placeholder: UIImage(resource: .stubCard)
        ) { result in

            if case .failure(let error) = result {
                print(error)
            }
        }

        cell.dateLabel.text = photo.createdAt.map {
            dateFormatter.string(from: $0)
        }

        cell.setIsLiked(photo.isLiked)

    }

    //MARK: - UI Setup

    private func setupViews() {
        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(tableView)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    private func configTableView() {
        tableView.delegate = self
        tableView.dataSource = self

        tableView.register(
            ImagesListCell.self,
            forCellReuseIdentifier: ImagesListCell.reuseIdentifier
        )
        view.backgroundColor = UIColor(resource: .ypBlack)
        tableView.backgroundColor = UIColor(resource: .ypBlack)
        tableView.separatorStyle = .none

        tableView.contentInset = UIEdgeInsets(
            top: 12,
            left: 0,
            bottom: 12,
            right: 0
        )
    }

}
