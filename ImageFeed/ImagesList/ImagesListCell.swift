//
//  ImagesListCell.swift
//  ImageFeed
//
//  Created by Dmitry Zherebyatnikov on 30.04.2026.
//

import Kingfisher
import UIKit

protocol ImagesListCellDelegate: AnyObject {
    func imageListCellDidTapLike(_ cell: ImagesListCell)
}

final class ImagesListCell: UITableViewCell {
    static let reuseIdentifier = "ImagesListCell"
    weak var delegate: ImagesListCellDelegate?

    let cellImage = UIImageView()

    let likeButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setImage(
            UIImage(resource: .likeButtonOff),
            for: .normal
        )

        button.setImage(
            UIImage(resource: .likeButtonOn),
            for: .selected
        )

        return button
    }()

    let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13)
        label.textColor = UIColor(resource: .ypWhite)
        label.textAlignment = .natural
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    private let gradientView: UIImageView = {
        let imageView = UIImageView(
            image: UIImage(resource: .rectangle168)
        )
        imageView.contentMode = .scaleToFill
        return imageView
    }()

    override init(
        style: UITableViewCell.CellStyle,
        reuseIdentifier: String?
    ) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        setupViews()
        setupConstraints()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    private func setupViews() {
        selectionStyle = .none

        cellImage.translatesAutoresizingMaskIntoConstraints = false
        likeButton.translatesAutoresizingMaskIntoConstraints = false
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
        gradientView.translatesAutoresizingMaskIntoConstraints = false

        backgroundColor = UIColor(resource: .ypBlack)
        contentView.backgroundColor = UIColor(resource: .ypBlack)

        cellImage.contentMode = .scaleAspectFill
        cellImage.clipsToBounds = true
        cellImage.layer.cornerRadius = 16

        contentView.addSubview(cellImage)
        contentView.addSubview(gradientView)
        contentView.addSubview(likeButton)
        contentView.addSubview(dateLabel)

        likeButton.addTarget(
            self,
            action: #selector(likeButtonTapped),
            for: .touchUpInside
        )
    }

    @objc private func likeButtonTapped() {
        delegate?.imageListCellDidTapLike(self)
    }

    func setIsLiked(_ isLiked: Bool) {
        likeButton.isSelected = isLiked
        likeButton.accessibilityIdentifier =
            isLiked ? "like button on" : "like button off"
    }

    private func setupConstraints() {
        NSLayoutConstraint.activate([
            likeButton.widthAnchor.constraint(equalToConstant: 44),
            likeButton.heightAnchor.constraint(equalToConstant: 44),
            likeButton.topAnchor.constraint(equalTo: cellImage.topAnchor),
            likeButton.trailingAnchor.constraint(
                equalTo: cellImage.trailingAnchor
            ),
            dateLabel.leadingAnchor.constraint(
                equalTo: cellImage.leadingAnchor,
                constant: 8
            ),

            dateLabel.bottomAnchor.constraint(
                equalTo: cellImage.bottomAnchor,
                constant: -8
            ),
            cellImage.topAnchor.constraint(
                equalTo: contentView.topAnchor,
                constant: 4
            ),

            cellImage.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 16
            ),

            cellImage.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -16
            ),

            cellImage.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor,
                constant: -4
            ),
            gradientView.leadingAnchor.constraint(
                equalTo: cellImage.leadingAnchor
            ),

            gradientView.trailingAnchor.constraint(
                equalTo: cellImage.trailingAnchor
            ),

            gradientView.bottomAnchor.constraint(
                equalTo: cellImage.bottomAnchor
            ),

            gradientView.heightAnchor.constraint(
                equalToConstant: 30
            ),
        ])
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        cellImage.kf.cancelDownloadTask()
    }
}
