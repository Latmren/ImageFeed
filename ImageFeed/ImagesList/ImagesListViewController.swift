//
//  ImagesListViewController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 19.04.2026.
//

import Kingfisher
import Logging
import UIKit

protocol ImagesListViewControllerProtocol: AnyObject {
    var presenter: ImagesListPresenterProtocol? { get set }

    func updateTableViewAnimated(with photos: [Photo])

    func updateLike(at index: Int, with photo: Photo)
    func setLikeProgressVisible(_ isVisible: Bool)
}

final class ImagesListViewController: UIViewController,
    ImagesListViewControllerProtocol
{

    // MARK: - UI

    private let tableView = UITableView(
        frame: .zero,
        style: .plain
    )

    // MARK: - Properties

    var presenter: ImagesListPresenterProtocol?

    private var photos: [Photo] = []

    private let logger = Logger(label: "ImagesListViewController")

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

        presenter?.viewDidLoad()
    }

}

// MARK: - UITableViewDelegate

extension ImagesListViewController: UITableViewDelegate {
    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {

        let photo = photos[indexPath.row]
        let imageURL = URL(string: photo.largeImageURLString)

        let viewController = SingleImageViewController()
        viewController.modalPresentationStyle = .fullScreen
        viewController.imageURL = imageURL
        viewController.imageSize = photo.size

        present(viewController, animated: true)
    }
}

extension ImagesListViewController: ImagesListCellDelegate {
    func imageListCellDidTapLike(_ cell: ImagesListCell) {
        guard let indexPath = tableView.indexPath(for: cell) else { return }

        presenter?.changeLike(at: indexPath.row)
    }
}

// MARK: - UITableViewDataSource

extension ImagesListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int)
        -> Int
    {
        photos.count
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
        let isLastRow = indexPath.row + 1 == photos.count

        if isLastRow {
            presenter?.fetchNextPage()
        }
    }
}

// MARK: - Private Methods

extension ImagesListViewController {

    func updateTableViewAnimated(with photos: [Photo]) {
        let oldCount = self.photos.count
        let newCount = photos.count

        self.photos = photos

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
        let imageURL = URL(string: photo.thumbImageURLString)

        cell.cellImage.kf.indicatorType = .activity

        cell.cellImage.kf.setImage(
            with: imageURL,
            placeholder: UIImage(resource: .stubCard)
        ) { result in

            if case .failure(let error) = result {
                self.logger.error(
                    "Failed to load thumbnail",
                    metadata: [
                        "error": "\(error)"
                    ]
                )
            }
        }

        cell.dateLabel.text = photo.createdAt.map {
            dateFormatter.string(from: $0)
        }

        cell.setIsLiked(photo.isLiked)

    }

    func updateLike(at index: Int, with photo: Photo) {
        photos[index] = photo

        let indexPath = IndexPath(row: index, section: 0)

        guard let cell = tableView.cellForRow(at: indexPath) as? ImagesListCell
        else {
            return
        }

        cell.setIsLiked(photo.isLiked)
    }

    func setLikeProgressVisible(_ isVisible: Bool) {
        if isVisible {
            UIBlockingProgressHUD.show()
        } else {
            UIBlockingProgressHUD.dismiss()
        }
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
