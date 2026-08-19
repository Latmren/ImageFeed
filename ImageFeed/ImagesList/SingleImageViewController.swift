//
//  SingleImageViewController.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 10.05.2026.
//

import Kingfisher
import Logging
import UIKit

final class SingleImageViewController: UIViewController {
    // MARK: - Properties

    var imageSize: CGSize?

    var imageURL: URL?
    private var image: UIImage?

    private let logger = Logger(label: "SingleImageViewController")

    // MARK: - UI
    private let scrollView = UIScrollView()

    private let imageView = UIImageView()

    private let backButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setImage(
            UIImage(resource: .navBackButton),
            for: .normal
        )

        button.accessibilityIdentifier = "back button"
        return button
    }()

    private let shareButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setImage(
            UIImage(resource: .sharingButton),
            for: .normal
        )
        return button
    }()

    private let activityIndicator = UIActivityIndicatorView(
        style: .large
    )

    // MARK: - IBActions
    @objc private func didTapBackButton() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func didTapShareButton() {
        guard let image else { return }
        let share = UIActivityViewController(
            activityItems: [image],
            applicationActivities: nil
        )
        present(share, animated: true, completion: nil)
    }

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .ypBlack

        setupViews()
        setupConstraints()
        setupActions()

        scrollViewInitialize()
        loadImage()
    }

    // MARK: - UI setup

    private func setupViews() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        imageView.translatesAutoresizingMaskIntoConstraints = true

        backButton.translatesAutoresizingMaskIntoConstraints = false
        shareButton.translatesAutoresizingMaskIntoConstraints = false
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(imageView)

        view.addSubview(backButton)
        view.addSubview(shareButton)
        view.addSubview(activityIndicator)
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(
                equalTo: view.topAnchor
            ),
            scrollView.leadingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.leadingAnchor
            ),
            scrollView.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor
            ),
            scrollView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            ),

            backButton.widthAnchor.constraint(
                equalToConstant: 48
            ),
            backButton.heightAnchor.constraint(
                equalToConstant: 48
            ),
            backButton.leadingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.leadingAnchor,
                constant: 8
            ),
            backButton.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 8
            ),

            shareButton.widthAnchor.constraint(
                equalToConstant: 51
            ),
            shareButton.heightAnchor.constraint(
                equalTo: shareButton.widthAnchor
            ),
            shareButton.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),
            shareButton.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor,
                constant: -16
            ),

            activityIndicator.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),
            activityIndicator.centerYAnchor.constraint(
                equalTo: view.centerYAnchor
            ),
        ])
    }

    private func setupActions() {
        backButton.addTarget(
            self,
            action: #selector(didTapBackButton),
            for: .touchUpInside
        )

        shareButton.addTarget(
            self,
            action: #selector(didTapShareButton),
            for: .touchUpInside
        )
    }

    // MARK: - Private Methods
    private func loadImage() {
        guard let imageURL else { return }

        UIBlockingProgressHUD.show()

        imageView.kf.setImage(with: imageURL) { [weak self] result in
            UIBlockingProgressHUD.dismiss()

            guard let self else { return }

            switch result {
            case .success(let value):
                self.image = value.image
                self.imageInitialize()
            case .failure(let error):
                self.logger.error(
                    "Failed to load full-size image",
                    metadata: [
                        "error": "\(error)",
                        "url": "\(imageURL)",
                    ]
                )

                self.showError()
            }
        }
    }

    private func showError() {
        let alert = UIAlertController(
            title: nil,
            message: "Что-то пошло не так. Попробовать ещё раз?",
            preferredStyle: .alert
        )

        let cancelAction = UIAlertAction(
            title: "Не надо",
            style: .cancel
        )

        let retryAction = UIAlertAction(
            title: "Повторить",
            style: .default
        ) { [weak self] _ in
            self?.loadImage()
        }

        alert.addAction(cancelAction)
        alert.addAction(retryAction)

        present(alert, animated: true)
    }

    private func initialRescaleAndCenterImageInScrollView() {
        guard let imageSize else { return }

        view.layoutIfNeeded()

        let visibleRectSize = scrollView.bounds.size

        let hScale = visibleRectSize.width / imageSize.width
        let vScale = visibleRectSize.height / imageSize.height
        let scale = min(
            scrollView.maximumZoomScale,
            max(scrollView.minimumZoomScale, max(hScale, vScale))
        )

        scrollView.setZoomScale(scale, animated: false)
        scrollView.layoutIfNeeded()

        let newContentSize = scrollView.contentSize

        let x = (visibleRectSize.width - newContentSize.width) / 2
        let y = (visibleRectSize.height - newContentSize.height) / 2

        scrollView.contentInset = UIEdgeInsets(
            top: y,
            left: x,
            bottom: y,
            right: x
        )

    }

    private func centerImageInScrollView() {
        let visibleRectSize = scrollView.bounds.size
        let newContentSize = scrollView.contentSize

        let x = max(0, (visibleRectSize.width - newContentSize.width) / 2)
        let y = max(0, (visibleRectSize.height - newContentSize.height) / 2)

        scrollView.contentInset = UIEdgeInsets(
            top: y,
            left: x,
            bottom: y,
            right: x
        )
    }

    private func imageInitialize() {
        guard let image, let imageSize else { return }

        imageView.image = image
        imageView.frame.size = imageSize

        initialRescaleAndCenterImageInScrollView()
    }

    private func scrollViewInitialize() {
        scrollView.delegate = self
        scrollView.minimumZoomScale = 0.1
        scrollView.maximumZoomScale = 1.25
    }
}

// MARK: - UIScrollViewDelegate
extension SingleImageViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }
    func scrollViewDidEndZooming(
        _ scrollView: UIScrollView,
        with view: UIView?,
        atScale scale: CGFloat
    ) {
        centerImageInScrollView()
    }
}
